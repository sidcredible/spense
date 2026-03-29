import 'package:hive/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'user.g.dart';

@HiveType(typeId: 0)
class User {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String name;
  
  @HiveField(2)
  final String email;
  
  @HiveField(3)
  final String? phone;
  
  @HiveField(4)
  final String? avatarUrl;
  
  @HiveField(5)
  final String defaultCurrency;
  
  @HiveField(6)
  final bool isContactSyncEnabled;
  
  @HiveField(7)
  final bool isSmsSyncEnabled;
  
  @HiveField(8)
  final DateTime createdAt;
  
  @HiveField(9)
  final DateTime updatedAt;
  
  @HiveField(10)
  final DateTime? phoneVerifiedAt;
  
  @HiveField(11)
  final String authProvider;
  
  @HiveField(12)
  final Map<String, dynamic>? userMetadata;
  
  User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatarUrl,
    this.defaultCurrency = 'INR',
    this.isContactSyncEnabled = false,
    this.isSmsSyncEnabled = false,
    required this.createdAt,
    required this.updatedAt,
    this.phoneVerifiedAt,
    required this.authProvider,
    this.userMetadata,
  }) : assert(email.contains('@') || email.isEmpty),
       assert(phone == null || phone.isNotEmpty),
       assert(defaultCurrency.length == 3);
  
  // Phone verification helper
  bool get isPhoneVerified => phoneVerifiedAt != null;
  
  // Factory constructor to create a User from Supabase User
  factory User.fromSupabaseUser(AuthUser supabaseUser) {
    final now = DateTime.now();
    // Determine auth provider from metadata if available
    String provider = 'email';
    if (supabaseUser.userMetadata != null) {
      if (supabaseUser.userMetadata!.containsKey('provider')) {
        provider = supabaseUser.userMetadata!['provider'] as String;
      } else if (supabaseUser.userMetadata!.containsKey('iss')) {
        // Handle common OAuth issuers
        final issuer = supabaseUser.userMetadata!['iss'] as String;
        if (issuer.contains('google')) provider = 'google';
        else if (issuer.contains('apple')) provider = 'apple';
      }
    }
    
    return User(
      id: supabaseUser.id,
      name: supabaseUser.userMetadata?['full_name'] as String? ?? 'User',
      email: supabaseUser.email ?? '',
      avatarUrl: supabaseUser.userMetadata?['avatar_url'] as String?,
      createdAt: now,
      updatedAt: now,
      authProvider: provider,
      userMetadata: supabaseUser.userMetadata,
    );
  }
  
  // Factory constructor to create a User from JSON (Supabase response)
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'User',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      defaultCurrency: json['default_currency'] as String? ?? 'INR',
      isContactSyncEnabled: json['is_contact_sync_enabled'] as bool? ?? false,
      isSmsSyncEnabled: json['is_sms_sync_enabled'] as bool? ?? false,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'] as String) 
          : DateTime.now(),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at'] as String) 
          : DateTime.now(),
      phoneVerifiedAt: json['phone_verified_at'] != null
          ? DateTime.parse(json['phone_verified_at'] as String)
          : null,
      authProvider: json['auth_provider'] as String? ?? 'email',
      userMetadata: json['user_metadata'] as Map<String, dynamic>?,
    );
  }
  
  // Convert User to JSON (for Supabase)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'avatar_url': avatarUrl,
      'default_currency': defaultCurrency,
      'is_contact_sync_enabled': isContactSyncEnabled,
      'is_sms_sync_enabled': isSmsSyncEnabled,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'phone_verified_at': phoneVerifiedAt?.toIso8601String(),
      'auth_provider': authProvider,
      'user_metadata': userMetadata,
    };
  }
  
  // Copy with method for creating a new instance with some updated fields
  User copyWith({
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    String? defaultCurrency,
    bool? isContactSyncEnabled,
    bool? isSmsSyncEnabled,
    DateTime? updatedAt,
    DateTime? phoneVerifiedAt,
    String? authProvider,
    Map<String, dynamic>? userMetadata,
  }) {
    return User(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      isContactSyncEnabled: isContactSyncEnabled ?? this.isContactSyncEnabled,
      isSmsSyncEnabled: isSmsSyncEnabled ?? this.isSmsSyncEnabled,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      phoneVerifiedAt: phoneVerifiedAt ?? this.phoneVerifiedAt,
      authProvider: authProvider ?? this.authProvider,
      userMetadata: userMetadata ?? this.userMetadata,
    );
  }
} 