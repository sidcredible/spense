# Spense Setup Guide

This guide will help you set up Spense with phone verification enabled.

## Prerequisites

- Flutter installed (2.10.0 or newer)
- Supabase account
- Twilio account for SMS (optional for testing)

## 1. Supabase Setup

### 1.1 Create a New Supabase Project

1. Go to [Supabase](https://supabase.com) and create a new project
2. Note your project URL and anon key
3. Go to the SQL Editor in your Supabase dashboard

### 1.2 Database Schema

Run the following SQL scripts in the SQL Editor:

1. Run the main schema.sql from the project
2. Run the schema update script from `db/schema_update.sql`
3. Create the user_otps table:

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

### 1.3 Deploy Edge Functions

1. Install the Supabase CLI:
   ```bash
   npm install -g supabase
   ```

2. Login to Supabase:
   ```bash
   supabase login
   ```

3. Link your project:
   ```bash
   supabase link --project-ref <your-project-ref>
   ```

4. Deploy the edge functions:
   ```bash
   supabase functions deploy send-phone-otp
   supabase functions deploy verify-phone-otp
   ```

5. (Optional) Set up Twilio environment variables:
   ```bash
   supabase secrets set TWILIO_ACCOUNT_SID=<your-account-sid>
   supabase secrets set TWILIO_AUTH_TOKEN=<your-auth-token>
   supabase secrets set TWILIO_PHONE_NUMBER=<your-twilio-phone>
   ```

## 2. Flutter App Setup

### 2.1 Update Supabase Credentials

1. Open `lib/main.dart`
2. Update the Supabase URL and anon key:

```dart
await Supabase.initialize(
  url: 'https://your-project.supabase.co',
  anonKey: 'your-anon-key',
);
```

### 2.2 Set Up Deep Links (OAuth Redirect)

For Android:
1. Create a file at `android/app/src/main/AndroidManifest.xml` with:

```xml
<manifest ...>
  <application ...>
    <activity ...>
      <!-- ... other activity elements ... -->
      
      <!-- Add this intent filter for deep linking -->
      <intent-filter>
        <action android:name="android.intent.action.VIEW" />
        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />
        <!-- Accepts URIs that begin with "io.supabase.spense://login-callback" -->
        <data android:scheme="io.supabase.spense" android:host="login-callback" />
      </intent-filter>
    </activity>
  </application>
</manifest>
```

For iOS:
1. Open `ios/Runner/Info.plist` and add:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLName</key>
    <string>io.supabase.spense</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>io.supabase.spense</string>
    </array>
  </dict>
</array>
```

### 2.3 Run Flutter Build Runner

Generate the Hive adapters:

```bash
flutter pub run build_runner build
```

### 2.4 Install Dependencies

```bash
flutter pub add hive hive_flutter path_provider get supabase_flutter pinput
```

## 3. Testing the Flow

1. Run the app:
   ```bash
   flutter run
   ```

2. Test the OAuth login:
   - Click "Google" or "Apple" on the login screen
   - Sign in with your Google/Apple account
   - You should be redirected to the phone verification screen

3. Test the phone verification flow:
   - Enter your phone number
   - If using the development version, the OTP will be printed in the Supabase Edge Function logs
   - Enter the OTP
   - Verify that you're redirected to the home screen
   - Check that your phone is shown as verified in the user profile

## 4. Debugging Tips

1. View Edge Function logs in the Supabase dashboard
2. Check Redis cache or the user_otps table for OTP status
3. Verify user profile data in the profiles table
4. Check user.phoneVerifiedAt in the Flutter app using debugger

## 5. Production Considerations

1. Implement rate limiting for OTP generation
2. Add proper error handling and user feedback
3. Configure Twilio for production use
4. Set up proper environment variable management
5. Add proper analytics and monitoring
6. Consider adding additional security measures like app-specific passwords 