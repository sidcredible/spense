import 'package:hive/hive.dart';

part 'expense.g.dart';

@HiveType(typeId: 2)
class Expense {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String description;
  
  @HiveField(2)
  final double amount;
  
  @HiveField(3)
  final DateTime date;
  
  @HiveField(4)
  final String categoryId;
  
  @HiveField(5)
  final String groupId;
  
  @HiveField(6)
  final String paidByUserId;
  
  @HiveField(7)
  final Map<String, double> splits; // userId -> amount owed
  
  @HiveField(8)
  final String? imageUrl;
  
  @HiveField(9)
  final DateTime createdAt;
  
  @HiveField(10)
  final DateTime updatedAt;
  
  @HiveField(11)
  final bool isDeleted;
  
  @HiveField(12)
  final int syncStatus; // 0: synced, 1: pending sync, 2: conflict
  
  Expense({
    required this.id,
    required this.description,
    required this.amount,
    required this.date,
    required this.categoryId,
    required this.groupId,
    required this.paidByUserId,
    required this.splits,
    this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.syncStatus = 0,
  });
  
  // Factory constructor from Supabase/JSON data
  factory Expense.fromJson(Map<String, dynamic> json) {
    // Convert splits from array to map
    final splitsData = json['splits'] as List;
    final Map<String, double> splitsMap = {};
    
    for (var split in splitsData) {
      splitsMap[split['user_id']] = split['amount'];
    }
    
    return Expense(
      id: json['id'],
      description: json['description'],
      amount: json['amount'],
      date: DateTime.parse(json['date']),
      categoryId: json['category_id'],
      groupId: json['group_id'],
      paidByUserId: json['paid_by_user_id'],
      splits: splitsMap,
      imageUrl: json['image_url'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      isDeleted: json['is_deleted'] ?? false,
      syncStatus: 0, // Synced since from server
    );
  }
  
  // Convert to JSON for Supabase
  Map<String, dynamic> toJson() {
    // Convert splits from map to array
    final List<Map<String, dynamic>> splitsData = [];
    
    splits.forEach((userId, amount) {
      splitsData.add({
        'user_id': userId,
        'amount': amount,
      });
    });
    
    return {
      'id': id,
      'description': description,
      'amount': amount,
      'date': date.toIso8601String(),
      'category_id': categoryId,
      'group_id': groupId,
      'paid_by_user_id': paidByUserId,
      'splits': splitsData,
      'image_url': imageUrl,
      'created_at': createdAt.toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
      'is_deleted': isDeleted,
    };
  }
  
  // Copy with method for creating immutable copies with changes
  Expense copyWith({
    String? id,
    String? description,
    double? amount,
    DateTime? date,
    String? categoryId,
    String? groupId,
    String? paidByUserId,
    Map<String, double>? splits,
    String? imageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    int? syncStatus,
  }) {
    return Expense(
      id: id ?? this.id,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      categoryId: categoryId ?? this.categoryId,
      groupId: groupId ?? this.groupId,
      paidByUserId: paidByUserId ?? this.paidByUserId,
      splits: splits ?? this.splits,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
} 