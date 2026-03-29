-- Create required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Profiles table (extends Supabase auth.users)
CREATE TABLE profiles (
  id UUID REFERENCES auth.users ON DELETE CASCADE,
  name TEXT,
  email TEXT,
  phone TEXT,
  avatar_url TEXT,
  default_currency TEXT DEFAULT 'INR',
  is_contact_sync_enabled BOOLEAN DEFAULT FALSE,
  is_sms_sync_enabled BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  PRIMARY KEY (id)
);

-- Create groups table
CREATE TABLE groups (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  name TEXT NOT NULL,
  image_url TEXT,
  created_by_user_id UUID REFERENCES profiles(id),
  default_split_type TEXT DEFAULT 'equal',
  default_currency TEXT DEFAULT 'INR',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  is_deleted BOOLEAN DEFAULT FALSE
);

-- Create group members table
CREATE TABLE group_members (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  group_id UUID REFERENCES groups(id) ON DELETE CASCADE,
  user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
  joined_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (group_id, user_id)
);

-- Create expenses table
CREATE TABLE expenses (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  description TEXT NOT NULL,
  amount DECIMAL(10, 2) NOT NULL,
  date TIMESTAMPTZ NOT NULL,
  category_id TEXT NOT NULL,
  group_id UUID REFERENCES groups(id) ON DELETE CASCADE,
  paid_by_user_id UUID REFERENCES profiles(id),
  image_url TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  is_deleted BOOLEAN DEFAULT FALSE
);

-- Create expense splits table
CREATE TABLE expense_splits (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  expense_id UUID REFERENCES expenses(id) ON DELETE CASCADE,
  user_id UUID REFERENCES profiles(id),
  amount DECIMAL(10, 2) NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (expense_id, user_id)
);

-- Create settlements table
CREATE TABLE settlements (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  group_id UUID REFERENCES groups(id) ON DELETE CASCADE,
  from_user_id UUID REFERENCES profiles(id),
  to_user_id UUID REFERENCES profiles(id),
  amount DECIMAL(10, 2) NOT NULL,
  settled_at TIMESTAMPTZ DEFAULT NOW(),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create OTP table for phone verification
CREATE TABLE IF NOT EXISTS user_otps (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  phone TEXT NOT NULL,
  otp TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  expires_at TIMESTAMPTZ NOT NULL,
  is_used BOOLEAN DEFAULT FALSE
);

-- Create index for faster OTP lookup
CREATE INDEX IF NOT EXISTS idx_user_otps_user_id ON user_otps(user_id);
CREATE INDEX IF NOT EXISTS idx_user_otps_phone ON user_otps(phone);

-- Create RLS policies

-- Profile policies
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own profile"
  ON profiles FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
  ON profiles FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Users can view other profiles if they share a group"
  ON profiles FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM group_members gm1
      JOIN group_members gm2 ON gm1.group_id = gm2.group_id
      WHERE gm1.user_id = auth.uid() AND gm2.user_id = profiles.id
    )
  );

-- Group policies
ALTER TABLE groups ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view groups they are members of"
  ON groups FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM group_members
      WHERE group_members.group_id = groups.id
      AND group_members.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can create groups"
  ON groups FOR INSERT
  WITH CHECK (created_by_user_id = auth.uid());

CREATE POLICY "Group creators can update their groups"
  ON groups FOR UPDATE
  USING (created_by_user_id = auth.uid());

-- Group members policies
ALTER TABLE group_members ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view group members of their groups"
  ON group_members FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM group_members gm
      WHERE gm.group_id = group_members.group_id
      AND gm.user_id = auth.uid()
    )
  );

CREATE POLICY "Group creators can add members"
  ON group_members FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM groups
      WHERE groups.id = group_members.group_id
      AND groups.created_by_user_id = auth.uid()
    )
  );

-- Expense policies
ALTER TABLE expenses ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view expenses of their groups"
  ON expenses FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM group_members
      WHERE group_members.group_id = expenses.group_id
      AND group_members.user_id = auth.uid()
    )
  );

CREATE POLICY "Group members can create expenses"
  ON expenses FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM group_members
      WHERE group_members.group_id = expenses.group_id
      AND group_members.user_id = auth.uid()
    )
  );

CREATE POLICY "Expense creators can update expenses"
  ON expenses FOR UPDATE
  USING (paid_by_user_id = auth.uid());

-- Expense splits policies
ALTER TABLE expense_splits ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view expense splits of their groups"
  ON expense_splits FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM expenses
      JOIN group_members ON group_members.group_id = expenses.group_id
      WHERE expenses.id = expense_splits.expense_id
      AND group_members.user_id = auth.uid()
    )
  );

CREATE POLICY "Expense creators can create splits"
  ON expense_splits FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM expenses
      WHERE expenses.id = expense_splits.expense_id
      AND expenses.paid_by_user_id = auth.uid()
    )
  );

-- Settlement policies
ALTER TABLE settlements ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view settlements of their groups"
  ON settlements FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM group_members
      WHERE group_members.group_id = settlements.group_id
      AND group_members.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can create settlements where they are the payer"
  ON settlements FOR INSERT
  WITH CHECK (from_user_id = auth.uid());

-- OTP policies
ALTER TABLE user_otps ENABLE ROW LEVEL SECURITY;

-- Only allow Edge Functions (service role) to access OTP table
CREATE POLICY "Only service role can access OTPs" 
  ON user_otps 
  USING (false);

-- Create stored procedures
CREATE OR REPLACE FUNCTION create_expense_with_splits(
  expense_data JSONB,
  splits_data JSONB
) RETURNS JSONB AS $$
DECLARE
  new_expense_id UUID;
  new_expense JSONB;
BEGIN
  -- Insert the expense
  INSERT INTO expenses (
    description,
    amount,
    date,
    category_id,
    group_id,
    paid_by_user_id,
    image_url
  ) VALUES (
    expense_data->>'description',
    (expense_data->>'amount')::DECIMAL,
    (expense_data->>'date')::TIMESTAMPTZ,
    expense_data->>'category_id',
    expense_data->>'group_id',
    expense_data->>'paid_by_user_id',
    expense_data->>'image_url'
  ) RETURNING id INTO new_expense_id;
  
  -- Insert the splits
  FOR i IN 0..jsonb_array_length(splits_data) - 1 LOOP
    INSERT INTO expense_splits (
      expense_id,
      user_id,
      amount
    ) VALUES (
      new_expense_id,
      splits_data->i->>'user_id',
      (splits_data->i->>'amount')::DECIMAL
    );
  END LOOP;
  
  -- Return the created expense
  SELECT jsonb_build_object(
    'id', id,
    'description', description,
    'amount', amount,
    'date', date,
    'category_id', category_id,
    'group_id', group_id,
    'paid_by_user_id', paid_by_user_id,
    'image_url', image_url,
    'created_at', created_at,
    'updated_at', updated_at,
    'is_deleted', is_deleted,
    'splits', (
      SELECT jsonb_agg(jsonb_build_object(
        'user_id', user_id,
        'amount', amount
      ))
      FROM expense_splits
      WHERE expense_id = new_expense_id
    )
  ) INTO new_expense
  FROM expenses
  WHERE id = new_expense_id;
  
  RETURN new_expense;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Triggers

-- Update updated_at columns
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_profiles_updated_at
BEFORE UPDATE ON profiles
FOR EACH ROW
EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_groups_updated_at
BEFORE UPDATE ON groups
FOR EACH ROW
EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_expenses_updated_at
BEFORE UPDATE ON expenses
FOR EACH ROW
EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_expense_splits_updated_at
BEFORE UPDATE ON expense_splits
FOR EACH ROW
EXECUTE FUNCTION update_updated_at();

-- Create a trigger to automatically create a profile when a user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, name, email, avatar_url)
  VALUES (
    NEW.id,
    NEW.raw_user_meta_data->>'full_name',
    NEW.email,
    NEW.raw_user_meta_data->>'avatar_url'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user(); -- Create a function to get the server timestamp
CREATE OR REPLACE FUNCTION get_server_timestamp()
RETURNS JSONB AS $$
BEGIN
  RETURN jsonb_build_object(
    'timestamp', NOW(),
    'message', 'Connection successful'
  );
END;
$$ LANGUAGE plpgsql; -- Add new columns to profiles table for phone verification and auth provider
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS phone_verified_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS auth_provider TEXT NOT NULL DEFAULT 'email';

-- Create index for faster querying by auth provider
CREATE INDEX IF NOT EXISTS idx_users_auth_provider ON public.profiles(auth_provider);

-- Update RLS policies to include new fields
DROP POLICY IF EXISTS "Users can view their own profile" ON public.profiles;
CREATE POLICY "Users can view their own profile" 
ON public.profiles 
FOR SELECT 
USING (auth.uid() = id);

DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;
CREATE POLICY "Users can update their own profile" 
ON public.profiles 
FOR UPDATE 
USING (auth.uid() = id);

-- Create function for phone verification
CREATE OR REPLACE FUNCTION public.verify_phone()
RETURNS TRIGGER AS $$
BEGIN
  IF OLD.phone IS DISTINCT FROM NEW.phone THEN
    -- Reset verification if phone changes
    NEW.phone_verified_at = NULL;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger to handle phone changes
DROP TRIGGER IF EXISTS on_phone_change ON public.profiles;
CREATE TRIGGER on_phone_change
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE PROCEDURE public.verify_phone();

-- Function to mark phone as verified (to be called from Edge Function)
CREATE OR REPLACE FUNCTION public.mark_phone_verified(user_id UUID)
RETURNS VOID AS $$
BEGIN
  UPDATE public.profiles
  SET phone_verified_at = NOW()
  WHERE id = user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER; 