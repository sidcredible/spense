# Supabase Connection Test Guide

This guide will help you run and validate your Supabase connection for the Spense app.

## What's Already Set Up

The app has been configured with your Supabase credentials:

- **Project URL**: `https://mehwczvqclwqtbdfqdne.supabase.co`
- **Anon Key**: Your anon key has been configured in the app

## Running the Connection Test

1. **Start the app**:
   ```bash
   flutter run
   ```

2. **Initial Test Screen**:
   The app will automatically open the connection test screen when it starts.

3. **Check Connection Status**:
   - 🟢 **Success**: You'll see a green check mark if the connection is successful
   - 🔴 **Failure**: You'll see an error message with details about what went wrong

4. **Continue to App**:
   If the connection is successful, click "Continue to App" to proceed to the main application.

## What the Test Does

The test performs the following actions:

1. Initializes Supabase with your project credentials
2. Calls the `get_server_timestamp` RPC function on your Supabase project
3. Validates that a response is received
4. Displays the result

## SQL Setup Required

Before testing, run this SQL in your Supabase SQL Editor:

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

## Troubleshooting Connection Issues

If you encounter connection errors:

1. **Check Credentials**:
   - Verify that the URL and anon key in `main.dart` match your Supabase project

2. **Check SQL Function**:
   - Make sure the `get_server_timestamp` function exists in your Supabase database
   - Run the SQL script above in the SQL Editor

3. **Network Issues**:
   - Ensure your device has internet connectivity
   - Check if there are any firewall issues blocking the connection

4. **Supabase Status**:
   - Check if Supabase is experiencing any outages at [status.supabase.com](https://status.supabase.com)

## Next Steps

Once the connection test passes, you can proceed to:

1. Run the actual phone verification setup as outlined in the `SETUP.md` file
2. Set up the database schema from `schema.sql` and `schema_update.sql`
3. Deploy the edge functions for OTP verification

## Setting up the Supabase Database

Follow the instructions in `SETUP.md` to set up your Supabase database schema, which includes:

1. Running the primary schema script
2. Applying the schema update with phone verification fields
3. Creating OTP tables for phone verification 