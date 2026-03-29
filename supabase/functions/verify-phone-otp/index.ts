// Follow this setup guide to integrate the Deno runtime into your application:
// https://docs.deno.com/runtime/manual/getting_started/setup

import { serve } from "https://deno.land/std@0.131.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.7.1";

console.log("Hello from Phone OTP verification Edge Function!");

interface OtpVerificationRequest {
  otp: string;
  user_id: string;
}

serve(async (req) => {
  try {
    // Create a Supabase client with the service role key
    const supabaseClient = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
      {
        auth: {
          autoRefreshToken: false,
          persistSession: false,
          detectSessionInUrl: false,
        },
      }
    );

    // Parse request body
    const { otp, user_id } = await req.json() as OtpVerificationRequest;
    
    // Verify OTP exists and is valid
    if (!otp || !user_id) {
      return new Response(
        JSON.stringify({ error: "OTP and user_id are required" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // Get the stored OTP from the Redis cache or database
    // In a production environment, OTPs should be stored in Redis with expiration
    // For this prototype, we'll retrieve it from a simulated OTP table
    const { data: otpData, error: otpError } = await supabaseClient
      .from("user_otps")
      .select("otp, expires_at")
      .eq("user_id", user_id)
      .order("created_at", { ascending: false })
      .limit(1)
      .single();

    if (otpError || !otpData) {
      return new Response(
        JSON.stringify({ error: "No OTP found for this user" }),
        { status: 404, headers: { "Content-Type": "application/json" } }
      );
    }

    // Check if OTP has expired
    if (new Date(otpData.expires_at) < new Date()) {
      return new Response(
        JSON.stringify({ error: "OTP has expired" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // Check if OTP matches
    if (otpData.otp !== otp) {
      return new Response(
        JSON.stringify({ error: "Invalid OTP" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // OTP is valid, mark the phone as verified
    const { error: updateError } = await supabaseClient.rpc(
      "mark_phone_verified",
      { user_id }
    );

    if (updateError) {
      console.error("Error marking phone as verified:", updateError);
      return new Response(
        JSON.stringify({ error: "Failed to verify phone" }),
        { status: 500, headers: { "Content-Type": "application/json" } }
      );
    }

    // Delete the used OTP
    await supabaseClient
      .from("user_otps")
      .delete()
      .eq("user_id", user_id);

    return new Response(
      JSON.stringify({ success: true, message: "Phone verified successfully" }),
      { status: 200, headers: { "Content-Type": "application/json" } }
    );
  } catch (error) {
    console.error("Error verifying OTP:", error);
    
    return new Response(
      JSON.stringify({ error: "Internal server error" }),
      { status: 500, headers: { "Content-Type": "application/json" } }
    );
  }
}); 