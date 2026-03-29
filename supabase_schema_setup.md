# Supabase Schema Setup Guide

## Accessing the SQL Editor

1. Go to the [Supabase Dashboard](https://app.supabase.com)
2. Select your project: `mehwczvqclwqtbdfqdne`
3. In the left sidebar, click on "SQL Editor"
4. Click "New Query" to create a new SQL script

## Running the Schema Updates

### 1. Set up the timestamp function for testing

```sql
-- Create a function to get the server timestamp
CREATE OR REPLACE FUNCTION get_server_timestamp()
RETURNS JSONB AS $$
BEGIN
  RETURN jsonb_build_object(
    'timestamp', NOW(),
    'message', 'Connection successful'
  );
END;
$$ LANGUAGE plpgsql;
```

### 2. Set up the OTP table and user extensions

```sql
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

-- Set RLS policy for OTP table
ALTER TABLE user_otps ENABLE ROW LEVEL SECURITY;

-- Only allow Edge Functions (service role) to access OTP table
CREATE POLICY "Only service role can access OTPs" 
  ON user_otps 
  USING (false);
```

### 3. Create and set up the profiles table

```sql
-- Create the profiles table if it doesn't exist
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT,
  email TEXT,
  phone TEXT,
  avatar_url TEXT,
  default_currency TEXT DEFAULT 'INR',
  is_contact_sync_enabled BOOLEAN DEFAULT false,
  is_sms_sync_enabled BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create handle_new_user function if it doesn't exist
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

-- Create user trigger if it doesn't exist
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Now add the phone verification columns
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS phone_verified_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS auth_provider TEXT DEFAULT 'email';

-- Create index for faster querying by auth provider
CREATE INDEX IF NOT EXISTS idx_profiles_auth_provider ON public.profiles(auth_provider);

-- Create function for phone verification
CREATE OR REPLACE FUNCTION public.mark_phone_verified(user_id UUID)
RETURNS VOID AS $$
BEGIN
  UPDATE public.profiles
  SET phone_verified_at = NOW()
  WHERE id = user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create function for phone verification check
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

-- Enable RLS on profiles
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Create policies for profiles
CREATE POLICY "Users can view their own profile"
ON public.profiles FOR SELECT
USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
ON public.profiles FOR UPDATE
USING (auth.uid() = id);
```

## Testing the Setup

1. After running all the SQL scripts, go back to your Flutter app
2. Run the connection test by starting the app
3. If successful, you'll see a green checkmark
4. This confirms that both Supabase is set up correctly and your app can connect to it

## Next Steps

Once the schema is set up and the connection test passes:

1. Deploy the edge functions for OTP sending and verification
2. Test the phone verification flow
3. Complete the user profile setup

For any SQL errors, check the Supabase SQL Editor's output for details. 