-- Add new columns to profiles table for phone verification and auth provider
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