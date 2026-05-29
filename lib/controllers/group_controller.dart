import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../models/member.dart';
import '../services/local_storage_service.dart';

class SpenseGroup {
  final String id;
  final String name;
  final String? imageUrl;
  final List<Member> members;
  final String createdByUserId;
  final DateTime createdAt;

  const SpenseGroup({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.members,
    required this.createdByUserId,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'imageUrl': imageUrl,
        'members': members.map((m) => m.toJson()).toList(),
        'createdByUserId': createdByUserId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SpenseGroup.fromJson(Map<String, dynamic> json) => SpenseGroup(
        id: json['id'] as String,
        name: json['name'] as String,
        imageUrl: json['imageUrl'] as String?,
        members: (json['members'] as List<dynamic>)
            .map((m) => Member.fromJson(m as Map<String, dynamic>))
            .toList(),
        createdByUserId: json['createdByUserId'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class GroupExpense {
  final String id;
  final String groupId;
  final String description;
  final double amount;
  final String paidByMemberId;
  final Map<String, double> splits;
  final DateTime date;
  final String? category;

  const GroupExpense({
    required this.id,
    required this.groupId,
    required this.description,
    required this.amount,
    required this.paidByMemberId,
    required this.splits,
    required this.date,
    this.category,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'groupId': groupId,
        'description': description,
        'amount': amount,
        'paidByMemberId': paidByMemberId,
        'splits': splits,
        'date': date.toIso8601String(),
        'category': category,
      };

  factory GroupExpense.fromJson(Map<String, dynamic> json) => GroupExpense(
        id: json['id'] as String,
        groupId: json['groupId'] as String,
        description: json['description'] as String,
        amount: (json['amount'] as num).toDouble(),
        paidByMemberId: json['paidByMemberId'] as String,
        splits: (json['splits'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, (v as num).toDouble()),
        ),
        date: DateTime.parse(json['date'] as String),
        category: json['category'] as String?,
      );
}

class GroupController extends GetxController {
  static const _uuid = Uuid();
  static const _groupsKey = 'spense_groups_v1';
  static const _expensesKey = 'spense_group_expenses_v1';

  final _storage = LocalStorageService();

  final RxList<SpenseGroup> groups = <SpenseGroup>[].obs;
  final Rx<SpenseGroup?> selectedGroup = Rx<SpenseGroup?>(null);
  final RxList<GroupExpense> groupExpenses = <GroupExpense>[].obs;
  final RxBool isLoading = false.obs;

  static const _currentUserId = 'user_self';

  static final _selfMember = Member(
    id: _currentUserId,
    name: 'You',
    color: const Color(0xFF059669),
  );

  static const _memberColors = [
    Color(0xFF3B82F6),
    Color(0xFFA855F7),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
    Color(0xFFEF4444),
    Color(0xFF10B981),
    Color(0xFF8B5CF6),
  ];

  Member get selfMember => _selfMember;

  Member getMember(String id) {
    if (id == _currentUserId) return _selfMember;
    for (final group in groups) {
      final found = group.members.where((m) => m.id == id);
      if (found.isNotEmpty) return found.first;
    }
    return Member(id: id, name: 'Unknown', color: const Color(0xFF64748B));
  }

  Color getColorForIndex(int index) => _memberColors[index % _memberColors.length];

  @override
  void onInit() {
    super.onInit();
    _loadFromStorage();
  }

  Future<void> _loadFromStorage() async {
    await _storage.init();

    final groupsJson = _storage.getSettings(_groupsKey);
    if (groupsJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(groupsJson as String);
        groups.assignAll(
          decoded.map((e) => SpenseGroup.fromJson(e as Map<String, dynamic>)),
        );
      } catch (_) {}
    }

    final expensesJson = _storage.getSettings(_expensesKey);
    if (expensesJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(expensesJson as String);
        groupExpenses.assignAll(
          decoded.map((e) => GroupExpense.fromJson(e as Map<String, dynamic>)),
        );
      } catch (_) {}
    }
  }

  Future<void> _persistGroups() async {
    await _storage.saveSettings(
      _groupsKey,
      jsonEncode(groups.map((g) => g.toJson()).toList()),
    );
  }

  Future<void> _persistExpenses() async {
    await _storage.saveSettings(
      _expensesKey,
      jsonEncode(groupExpenses.map((e) => e.toJson()).toList()),
    );
  }

  List<GroupExpense> getExpensesForGroup(String groupId) {
    return groupExpenses.where((e) => e.groupId == groupId).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Map<String, double> calculateBalances(String groupId) {
    final expenses = getExpensesForGroup(groupId);
    final balances = <String, double>{};

    for (final expense in expenses) {
      balances[expense.paidByMemberId] =
          (balances[expense.paidByMemberId] ?? 0) + expense.amount;

      expense.splits.forEach((userId, amount) {
        balances[userId] = (balances[userId] ?? 0) - amount;
      });
    }

    return balances;
  }

  double getMyBalance(String groupId) {
    final balances = calculateBalances(groupId);
    return balances[_currentUserId] ?? 0;
  }

  double getTotalGroupSpending(String groupId) {
    return getExpensesForGroup(groupId).fold(0.0, (sum, e) => sum + e.amount);
  }

  List<Map<String, dynamic>> getSettlements(String groupId) {
    final balances = calculateBalances(groupId);
    final settlements = <Map<String, dynamic>>[];

    final debtors = <MapEntry<String, double>>[];
    final creditors = <MapEntry<String, double>>[];

    balances.forEach((userId, balance) {
      if (balance < -0.01) debtors.add(MapEntry(userId, balance));
      if (balance > 0.01) creditors.add(MapEntry(userId, balance));
    });

    debtors.sort((a, b) => a.value.compareTo(b.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

    int i = 0, j = 0;
    while (i < debtors.length && j < creditors.length) {
      final amount = [(-debtors[i].value), creditors[j].value].reduce((a, b) => a < b ? a : b);
      if (amount > 0.01) {
        settlements.add({
          'from': debtors[i].key,
          'to': creditors[j].key,
          'amount': double.parse(amount.toStringAsFixed(2)),
        });
      }
      debtors[i] = MapEntry(debtors[i].key, debtors[i].value + amount);
      creditors[j] = MapEntry(creditors[j].key, creditors[j].value - amount);
      if (debtors[i].value.abs() < 0.01) i++;
      if (creditors[j].value.abs() < 0.01) j++;
    }

    return settlements;
  }

  void createGroup(String name, List<Member> members) {
    final allMembers = [_selfMember, ...members];
    final group = SpenseGroup(
      id: 'grp_${_uuid.v4().substring(0, 8)}',
      name: name,
      members: allMembers,
      createdByUserId: _currentUserId,
      createdAt: DateTime.now(),
    );
    groups.add(group);
    _persistGroups();
  }

  void addExpenseToGroup({
    required String groupId,
    required String description,
    required double amount,
    required String paidByMemberId,
    required Map<String, double> splits,
    String? category,
  }) {
    final expense = GroupExpense(
      id: 'gexp_${_uuid.v4().substring(0, 8)}',
      groupId: groupId,
      description: description,
      amount: amount,
      paidByMemberId: paidByMemberId,
      splits: splits,
      date: DateTime.now(),
      category: category,
    );
    groupExpenses.add(expense);
    _persistExpenses();
  }

  void splitTransactionToGroup({
    required String groupId,
    required String description,
    required double amount,
    String? category,
  }) {
    final group = groups.firstWhere((g) => g.id == groupId);
    final equalSplit = amount / group.members.length;
    final splits = <String, double>{};
    for (final member in group.members) {
      splits[member.id] = double.parse(equalSplit.toStringAsFixed(2));
    }

    addExpenseToGroup(
      groupId: groupId,
      description: description,
      amount: amount,
      paidByMemberId: _currentUserId,
      splits: splits,
      category: category,
    );
  }
}
