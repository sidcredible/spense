import 'package:hive/hive.dart';

part 'group.g.dart';

@HiveType(typeId: 1)
class Group {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String name;
  
  @HiveField(2)
  final String? imageUrl;
  
  @HiveField(3)
  final List<String> memberIds;
  
  @HiveField(4)
  final String createdByUserId;
  
  @HiveField(5)
  final String defaultSplitType;
  
  @HiveField(6)
  final String defaultCurrency;
  
  @HiveField(7)
  final DateTime createdAt;
  
  @HiveField(8)
  final DateTime updatedAt;
  
  @HiveField(9)
  final bool isDeleted;
  
  @HiveField(10)
  final int syncStatus; // 0: synced, 1: pending sync, 2: conflict
  
  Group({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.memberIds,
    required this.createdByUserId,
    this.defaultSplitType = 'equal',
    this.defaultCurrency = 'INR',
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.syncStatus = 0,
  });
  
  // Factory constructor to create a Group from JSON (Supabase response)
  factory Group.fromJson(Map<String, dynamic> json) {
    // Extract memberIds from response
    List<String> memberIds = [];
    final membersData = json['members'] ?? [];
    
    if (membersData is List) {
      for (var member in membersData) {
        if (member is Map<String, dynamic> && member.containsKey('user_id')) {
          memberIds.add(member['user_id'] as String);
        }
      }
    }
    
    // If no members data is available, check if we have a different format
    if (memberIds.isEmpty && json.containsKey('member_ids')) {
      final memberIdsData = json['member_ids'];
      if (memberIdsData is List) {
        memberIds = List<String>.from(memberIdsData);
      }
    }

    return Group(
      id: json['id'] as String,
      name: json['name'] as String,
      imageUrl: json['image_url'] as String?,
      memberIds: memberIds,
      createdByUserId: json['created_by_user_id'] as String,
      defaultSplitType: json['default_split_type'] as String? ?? 'equal',
      defaultCurrency: json['default_currency'] as String? ?? 'INR',
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'] as String) 
          : DateTime.now(),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at'] as String) 
          : DateTime.now(),
      isDeleted: json['is_deleted'] as bool? ?? false,
      syncStatus: 0, // Synced since it's from the server
    );
  }
  
  // Convert Group to JSON (for Supabase)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image_url': imageUrl,
      'created_by_user_id': createdByUserId,
      'default_split_type': defaultSplitType,
      'default_currency': defaultCurrency,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_deleted': isDeleted,
    };
  }
  
  // Copy with method for creating a new instance with some updated fields
  Group copyWith({
    String? name,
    String? imageUrl,
    List<String>? memberIds,
    String? defaultSplitType,
    String? defaultCurrency,
    DateTime? updatedAt,
    bool? isDeleted,
    int? syncStatus,
  }) {
    return Group(
      id: id,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      memberIds: memberIds ?? this.memberIds,
      createdByUserId: createdByUserId,
      defaultSplitType: defaultSplitType ?? this.defaultSplitType,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
} 