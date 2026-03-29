import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart' as app_models;
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';

class AuthController extends GetxController {
  final _supabase = Supabase.instance.client;
  final _localStorage = LocalStorageService();
  final _supabaseService = SupabaseService();
  
  // Observable variables
  final Rx<app_models.User?> currentUser = Rx<app_models.User?>(null);
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isPhoneVerificationRequired = false.obs;
  
  @override
  void onInit() {
    super.onInit();
    // Load user from local storage
    _loadUserFromStorage();
    // Subscribe to auth state changes
    _subscribeToAuthChanges();
  }
  
  // Load user from local storage
  Future<void> _loadUserFromStorage() async {
    final user = await _localStorage.getUser();
    if (user != null) {
      currentUser.value = user;
      // Check if phone verification is required
      _checkPhoneVerificationStatus(user);
    }
  }
  
  // Check if phone verification is required for this user
  void _checkPhoneVerificationStatus(app_models.User user) {
    // Based on project requirements, phone verification is mandatory
    // If phone is not verified, set flag to true
    if (user.phone == null || !user.isPhoneVerified) {
      isPhoneVerificationRequired.value = true;
    } else {
      isPhoneVerificationRequired.value = false;
    }
  }
  
  // Subscribe to Supabase auth state changes
  void _subscribeToAuthChanges() {
    _supabase.auth.onAuthStateChange.listen((data) async {
      final AuthChangeEvent event = data.event;
      final Session? session = data.session;
      
      if (event == AuthChangeEvent.signedIn || event == AuthChangeEvent.userUpdated) {
        if (session != null) {
          // For actual implementation, this would work
          // Commented out for demo
          // await _handleSignedIn(session.user);
        }
      } else if (event == AuthChangeEvent.signedOut) {
        await _handleSignedOut();
      }
    });
  }
  
  // Login with a profile for demo purposes
  Future<void> loginWithProfile(Map<String, dynamic> profile) async {
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      // Create a user from the profile
      final user = app_models.User.fromJson(profile);
      
      // Save user locally
      await _localStorage.saveUser(user);
      
      // Update observable
      currentUser.value = user;
      
      // Check if phone verification is required
      _checkPhoneVerificationStatus(user);
    } catch (e) {
      errorMessage.value = 'Error handling demo login: $e';
    } finally {
      isLoading.value = false;
    }
  }
  
  // Handle signed out event
  Future<void> _handleSignedOut() async {
    // Clear local storage
    await _localStorage.clearUser();
    
    // Update observable
    currentUser.value = null;
    isPhoneVerificationRequired.value = false;
  }
  
  // Sign out
  Future<void> signOut() async {
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      await _supabase.auth.signOut();
      await _handleSignedOut();
    } catch (e) {
      errorMessage.value = 'Error signing out: $e';
    } finally {
      isLoading.value = false;
    }
  }
  
  // Update user profile
  Future<bool> updateUserProfile({
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    String? defaultCurrency,
    bool? isContactSyncEnabled,
    bool? isSmsSyncEnabled,
    DateTime? phoneVerifiedAt,
    String? authProvider,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      final user = currentUser.value;
      if (user == null) {
        errorMessage.value = 'No user logged in';
        return false;
      }
      
      final updatedUser = user.copyWith(
        name: name ?? user.name,
        email: email ?? user.email,
        phone: phone ?? user.phone,
        avatarUrl: avatarUrl ?? user.avatarUrl,
        defaultCurrency: defaultCurrency ?? user.defaultCurrency,
        isContactSyncEnabled: isContactSyncEnabled ?? user.isContactSyncEnabled,
        isSmsSyncEnabled: isSmsSyncEnabled ?? user.isSmsSyncEnabled,
        updatedAt: DateTime.now(),
        phoneVerifiedAt: phoneVerifiedAt,
        authProvider: authProvider ?? user.authProvider,
      );
      
      // Save to Supabase
      // Commented out for demo as we're not using real Supabase
      // final success = await _supabaseService.updateUserProfile(
      //   user.id, 
      //   updatedUser.toJson(),
      // );
      
      // For demo, just simulate success
      final success = true;
      
      if (success) {
        // Save locally
        await _localStorage.saveUser(updatedUser);
        
        // Update observable
        currentUser.value = updatedUser;
        
        // Check if phone verification is required
        _checkPhoneVerificationStatus(updatedUser);
      }
      
      return success;
    } catch (e) {
      errorMessage.value = 'Error updating profile: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }
} 