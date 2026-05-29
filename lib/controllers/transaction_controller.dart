import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/transaction.dart';
import '../services/contact_service.dart';
import '../services/local_storage_service.dart';

class TransactionController extends GetxController {
  final RxList<Transaction> transactions = <Transaction>[].obs;
  final RxDouble weeklySpending = 0.0.obs;
  final RxDouble lastWeekSpending = 0.0.obs;
  final RxInt newSyncCount = 0.obs;

  final _storage = LocalStorageService();

  @override
  void onInit() {
    super.onInit();
    _loadFromStorage();
  }

  void _loadFromStorage() {
    final saved = _storage.getAllTransactions();
    // Filter out any old mock transactions that may have been persisted
    final real = saved.where((t) => !RegExp(r'^t\d+$').hasMatch(t.id)).toList();
    if (real.length != saved.length) {
      _storage.saveAllTransactions(real);
    }
    transactions.value = real..sort((a, b) => b.date.compareTo(a.date));
    _recalculate();
  }

  Future<void> addTransactions(List<Transaction> newTxns) async {
    final existingIds = transactions.map((t) => t.id).toSet();
    int added = 0;
    for (final txn in newTxns) {
      if (!existingIds.contains(txn.id)) {
        transactions.add(txn);
        added++;
      }
    }
    if (added > 0) {
      transactions.sort((a, b) => b.date.compareTo(a.date));
      newSyncCount.value = added;
      _recalculate();
      await _saveToStorage();
    }
  }

  Future<void> updateTransaction(Transaction txn) async {
    final idx = transactions.indexWhere((t) => t.id == txn.id);
    if (idx >= 0) {
      transactions[idx] = txn;
      _recalculate();
      await _saveToStorage();
    }
  }

  Future<void> setCategory(Transaction txn, TransactionCategory category) =>
      updateTransaction(txn.copyWith(category: category));

  Future<void> setIrrelevant(Transaction txn, bool irrelevant) =>
      updateTransaction(txn.copyWith(isIrrelevant: irrelevant));

  /// Re-applies contact name resolution to already-imported transactions.
  /// Called after the contact list is loaded (e.g. on app open).
  Future<void> resolvePayees() async {
    final contacts = ContactService();
    if (!contacts.hasContacts) return;
    var changed = false;
    for (var i = 0; i < transactions.length; i++) {
      final t = transactions[i];
      final name = contacts.resolveName(t.merchant);
      if (name != null && name != t.merchant) {
        transactions[i] = t.copyWith(merchant: name);
        changed = true;
      }
    }
    if (changed) {
      transactions.refresh();
      await _saveToStorage();
    }
  }

  Future<void> _saveToStorage() async {
    await _storage.saveAllTransactions(transactions.toList());
  }

  void clearNewSyncCount() {
    newSyncCount.value = 0;
  }

  void _recalculate() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfLastWeek = startOfWeek.subtract(const Duration(days: 7));

    double thisWeek = 0;
    double lastWeek = 0;

    for (final t in transactions) {
      if (!_countsAsSpend(t)) continue;
      if (t.date.isAfter(startOfWeek)) {
        thisWeek += t.amount;
      } else if (t.date.isAfter(startOfLastWeek)) {
        lastWeek += t.amount;
      }
    }

    weeklySpending.value = thisWeek;
    lastWeekSpending.value = lastWeek;
  }

  /// A transaction counts towards spending when it's an outgoing debit that
  /// the user hasn't flagged as irrelevant.
  bool _countsAsSpend(Transaction t) =>
      t.type == PaymentType.debit && !t.isIrrelevant;

  List<Transaction> get recentTransactions =>
      transactions.where((t) => !t.isIrrelevant).take(5).toList();

  List<Transaction> getByCategory(TransactionCategory? category) {
    if (category == null) return transactions;
    return transactions.where((t) => t.category == category).toList();
  }

  bool _inRange(DateTime d, DateTimeRange? range) {
    if (range == null) return true;
    return !d.isBefore(range.start) && !d.isAfter(range.end);
  }

  /// Transactions within [range] (null = all), optionally filtered by category.
  List<Transaction> filtered({
    DateTimeRange? range,
    TransactionCategory? category,
    bool includeIrrelevant = true,
  }) {
    return transactions.where((t) {
      if (!includeIrrelevant && t.isIrrelevant) return false;
      if (category != null && t.category != category) return false;
      return _inRange(t.date, range);
    }).toList();
  }

  /// Total outgoing spend within [range] (excludes irrelevant + non-debits).
  double spendingInRange(DateTimeRange? range) => transactions
      .where((t) => _countsAsSpend(t) && _inRange(t.date, range))
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalDebits => spendingInRange(null);

  /// Category -> total spend within [range], sorted descending by amount.
  Map<TransactionCategory, double> categoryBreakdown([DateTimeRange? range]) {
    final map = <TransactionCategory, double>{};
    for (final t in transactions) {
      if (!_countsAsSpend(t) || !_inRange(t.date, range)) continue;
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {for (final e in entries) e.key: e.value};
  }

  /// Total income (credits/refunds) within [range].
  double incomeInRange(DateTimeRange? range) => transactions
      .where((t) =>
          (t.type == PaymentType.credit || t.type == PaymentType.refund) &&
          !t.isIrrelevant &&
          _inRange(t.date, range))
      .fold(0.0, (sum, t) => sum + t.amount);

  /// Daily spend totals within [range], ordered oldest -> newest. Used for the
  /// trend chart.
  List<MapEntry<DateTime, double>> dailySpend(DateTimeRange range) {
    final map = <DateTime, double>{};
    for (final t in transactions) {
      if (!_countsAsSpend(t) || !_inRange(t.date, range)) continue;
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      map[day] = (map[day] ?? 0) + t.amount;
    }
    final entries = map.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return entries;
  }
}
