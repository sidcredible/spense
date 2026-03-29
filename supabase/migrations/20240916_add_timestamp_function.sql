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