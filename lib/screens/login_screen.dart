import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../utils/theme.dart';
import '../widgets/avatar/spense_avatar.dart';
import 'phone_verification_screen.dart';
import 'app_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthController _authController = Get.find<AuthController>();
  bool _isLoading = false;

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      await _authController.loginWithProfile({
        'id': 'google-123456',
        'email': 'sid@example.com',
        'name': 'Siddhartha',
        'avatar_url': null,
        'auth_provider': 'google',
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (_authController.isPhoneVerificationRequired.value) {
        Get.to(() => const PhoneVerificationScreen());
      } else {
        Get.offAll(() => const AppShell());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithApple() async {
    setState(() => _isLoading = true);

    try {
      await _authController.loginWithProfile({
        'id': 'apple-123456',
        'email': 'sid@icloud.com',
        'name': 'Siddhartha',
        'avatar_url': null,
        'auth_provider': 'apple',
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (_authController.isPhoneVerificationRequired.value) {
        Get.to(() => const PhoneVerificationScreen());
      } else {
        Get.offAll(() => const AppShell());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SpenseColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(flex: 2),
              const SpenseAvatar(mood: AvatarMood.steady, size: 88),
              const SizedBox(height: 28),
              Text(
                'Welcome to Spense',
                style: Theme.of(context).textTheme.displaySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Track every rupee, split with friends,\nand know where your money goes.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: SpenseColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 2),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.g_mobiledata, size: 24),
                  label: const Text('Continue with Google'),
                  onPressed: _isLoading ? null : _signInWithGoogle,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.apple, size: 22),
                  label: const Text('Continue with Apple'),
                  onPressed: _isLoading ? null : _signInWithApple,
                ),
              ),
              const SizedBox(height: 24),
              if (_isLoading)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              Obx(() => _authController.errorMessage.value.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _authController.errorMessage.value,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: SpenseColors.negative,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : const SizedBox.shrink()),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
