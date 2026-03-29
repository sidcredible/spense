import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';

class PhoneVerificationService {
  final SupabaseClient _client = Supabase.instance.client;
  final AuthController _authController = Get.find<AuthController>();
  
  // Send OTP to a phone number
  Future<bool> sendOtp(String phoneNumber) async {
    try {
      // Normalize phone number (remove spaces, ensure proper format)
      final normalizedPhone = _normalizePhone(phoneNumber);
      
      // Update user's phone number in profile
      await _authController.updateUserProfile(phone: normalizedPhone);
      
      // Call Supabase function to send OTP
      final response = await _client.functions.invoke(
        'send-phone-otp',
        body: {
          'phone': normalizedPhone,
          'user_id': _authController.currentUser.value?.id,
        },
      );
      
      if (response.status != 200) {
        throw Exception('Failed to send OTP: ${response.data}');
      }
      
      return true;
    } catch (e) {
      print('Error sending OTP: $e');
      return false;
    }
  }
  
  // Verify OTP entered by user
  Future<bool> verifyOtp(String otp) async {
    try {
      // Call Supabase function to verify OTP
      final response = await _client.functions.invoke(
        'verify-phone-otp',
        body: {
          'otp': otp,
          'user_id': _authController.currentUser.value?.id,
        },
      );
      
      if (response.status != 200) {
        throw Exception('Failed to verify OTP: ${response.data}');
      }
      
      // Update local user with verified status
      final user = _authController.currentUser.value;
      if (user != null) {
        final updatedUser = user.copyWith(
          phoneVerifiedAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        
        // Save user locally through auth controller
        await _authController.updateUserProfile(
          phoneVerifiedAt: updatedUser.phoneVerifiedAt,
        );
      }
      
      return true;
    } catch (e) {
      print('Error verifying OTP: $e');
      return false;
    }
  }
  
  // Helper function to normalize phone numbers
  String _normalizePhone(String phone) {
    // Remove all non-digit characters
    final digitsOnly = phone.replaceAll(RegExp(r'\D'), '');
    
    // Ensure it has a country code (add +91 for India if none)
    if (!digitsOnly.startsWith('91') && digitsOnly.length == 10) {
      return '+91$digitsOnly';
    } else if (!phone.startsWith('+')) {
      return '+$digitsOnly';
    }
    
    return phone;
  }
} 