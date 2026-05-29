import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/user.dart';
import '../models/group.dart';
import '../models/expense.dart';
import '../models/transaction.dart';

class LocalStorageService {
  // Box names
  static const String _userBoxName = 'userBox';
  static const String _userKey = 'currentUser';
  static const String _groupsBoxName = 'groups_box';
  static const String _expensesBoxName = 'expenses_box';
  static const String _settingsBoxName = 'settings_box';
  static const String transactionsBoxName = 'transactions_box';
  static const String syncMetaBoxName = 'sync_meta_box';
  
  // Boxes - make them nullable for web safety
  Box<User>? _userBox;
  Box<Group>? _groupsBox;
  Box<Expense>? _expensesBox;
  Box? _settingsBox;
  Box<Transaction>? _transactionsBox;
  Box? _syncMetaBox;
  
  // Initialization tracking
  bool _isInitialized = false;
  bool _isWeb = false;
  
  // Singleton instance
  static final LocalStorageService _instance = LocalStorageService._internal();
  
  // Factory constructor
  factory LocalStorageService() => _instance;
  
  // Internal constructor
  LocalStorageService._internal() {
    _isWeb = kIsWeb;
  }
  
  // Initialize Hive
  Future<void> init() async {
    if (_isInitialized) return;
    
    if (_isWeb) {
      print('Initializing LocalStorageService for web');
      // For web, we'll use a simpler approach without Hive boxes
      // Just mark as initialized and handle data in memory
      _isInitialized = true;
      return;
    }
    
    try {
      // Register adapters if they haven't been registered already
      _registerAdaptersIfNeeded();
      
      // Open boxes safely - handle already open boxes
      _userBox = await _openBox<User>(_userBoxName);
      _groupsBox = await _openBox<Group>(_groupsBoxName);
      _expensesBox = await _openBox<Expense>(_expensesBoxName);
      _settingsBox = await _openBox(_settingsBoxName);
      _transactionsBox = await _openBox<Transaction>(transactionsBoxName);
      _syncMetaBox = await _openBox(syncMetaBoxName);
      
      _isInitialized = true;
      print('LocalStorageService initialized successfully');
    } catch (e) {
      print('Error initializing LocalStorageService: $e');
      // Mark as initialized anyway to prevent further errors
      _isInitialized = true;
    }
  }
  
  // Register adapters if they haven't been registered
  void _registerAdaptersIfNeeded() {
    try {
      if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(UserAdapter());
      if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(GroupAdapter());
      if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(ExpenseAdapter());
      if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(PaymentModeAdapter());
      if (!Hive.isAdapterRegistered(4)) Hive.registerAdapter(PaymentTypeAdapter());
      if (!Hive.isAdapterRegistered(5)) Hive.registerAdapter(TransactionCategoryAdapter());
      if (!Hive.isAdapterRegistered(6)) Hive.registerAdapter(TransactionAdapter());
    } catch (e) {
      print('Error registering adapters: $e');
    }
  }
  
  // Open a box safely
  Future<Box<T>?> _openBox<T>(String boxName) async {
    try {
      // Check if box is already open
      if (Hive.isBoxOpen(boxName)) {
        return Hive.box<T>(boxName);
      }
      return await Hive.openBox<T>(boxName);
    } catch (e) {
      print('Error opening box $boxName: $e');
      return null;
    }
  }
  
  // In-memory storage for web
  Map<String, dynamic> _webStorage = {};
  
  // User operations
  Future<void> saveUser(User user) async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      _webStorage[_userKey] = user;
      return;
    }
    
    if (_userBox != null) {
      await _userBox!.put(_userKey, user);
    }
  }
  
  Future<User?> getUser() async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      return _webStorage[_userKey] as User?;
    }
    
    return _userBox?.get(_userKey);
  }
  
  Future<void> clearUser() async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      _webStorage.remove(_userKey);
      return;
    }
    
    if (_userBox != null) {
      await _userBox!.delete(_userKey);
    }
  }
  
  // Group operations
  Future<void> saveGroups(List<Group> groups) async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      _webStorage[_groupsBoxName] = groups;
      return;
    }
    
    if (_groupsBox != null) {
      await _groupsBox!.clear();
      final Map<String, Group> groupsMap = {
        for (var group in groups) group.id: group
      };
      await _groupsBox!.putAll(groupsMap);
    }
  }
  
  Future<void> saveGroup(Group group) async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      var groups = (_webStorage[_groupsBoxName] as List<Group>? ?? []).toList();
      groups.removeWhere((g) => g.id == group.id);
      groups.add(group);
      _webStorage[_groupsBoxName] = groups;
      return;
    }
    
    if (_groupsBox != null) {
      await _groupsBox!.put(group.id, group);
    }
  }
  
  List<Group> getAllGroups() {
    if (!_isInitialized) {
      // Return empty list if not initialized yet
      return [];
    }
    
    if (_isWeb) {
      return (_webStorage[_groupsBoxName] as List<Group>? ?? []).toList();
    }
    
    return _groupsBox?.values.toList() ?? [];
  }
  
  Group? getGroup(String id) {
    if (!_isInitialized) return null;
    
    if (_isWeb) {
      final groups = _webStorage[_groupsBoxName] as List<Group>? ?? [];
      return groups.firstWhere((g) => g.id == id, orElse: () => null as Group);
    }
    
    return _groupsBox?.get(id);
  }
  
  Future<void> deleteGroup(String id) async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      var groups = (_webStorage[_groupsBoxName] as List<Group>? ?? []).toList();
      groups.removeWhere((g) => g.id == id);
      _webStorage[_groupsBoxName] = groups;
      return;
    }
    
    if (_groupsBox != null) {
      await _groupsBox!.delete(id);
    }
  }
  
  // Expense operations
  Future<void> saveExpenses(List<Expense> expenses) async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      _webStorage[_expensesBoxName] = expenses;
      return;
    }
    
    if (_expensesBox != null) {
      await _expensesBox!.clear();
      final Map<String, Expense> expensesMap = {
        for (var expense in expenses) expense.id: expense
      };
      await _expensesBox!.putAll(expensesMap);
    }
  }
  
  Future<void> saveExpense(Expense expense) async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      var expenses = (_webStorage[_expensesBoxName] as List<Expense>? ?? []).toList();
      expenses.removeWhere((e) => e.id == expense.id);
      expenses.add(expense);
      _webStorage[_expensesBoxName] = expenses;
      return;
    }
    
    if (_expensesBox != null) {
      await _expensesBox!.put(expense.id, expense);
    }
  }
  
  List<Expense> getAllExpenses() {
    if (!_isInitialized) return [];
    
    if (_isWeb) {
      return (_webStorage[_expensesBoxName] as List<Expense>? ?? []).toList();
    }
    
    return _expensesBox?.values.toList() ?? [];
  }
  
  List<Expense> getGroupExpenses(String groupId) {
    if (!_isInitialized) return [];
    
    if (_isWeb) {
      final expenses = _webStorage[_expensesBoxName] as List<Expense>? ?? [];
      return expenses.where((e) => e.groupId == groupId && !e.isDeleted).toList();
    }
    
    return _expensesBox?.values
        .where((expense) => expense.groupId == groupId && !expense.isDeleted)
        .toList() ?? [];
  }
  
  Expense? getExpense(String id) {
    if (!_isInitialized) return null;
    
    if (_isWeb) {
      final expenses = _webStorage[_expensesBoxName] as List<Expense>? ?? [];
      return expenses.firstWhere((e) => e.id == id, orElse: () => null as Expense);
    }
    
    return _expensesBox?.get(id);
  }
  
  Future<void> deleteExpense(String id) async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      final expense = getExpense(id);
      if (expense != null) {
        final updatedExpense = expense.copyWith(isDeleted: true);
        await saveExpense(updatedExpense);
      }
      return;
    }
    
    if (_expensesBox != null) {
      final expense = getExpense(id);
      if (expense != null) {
        final updatedExpense = expense.copyWith(isDeleted: true);
        await _expensesBox!.put(id, updatedExpense);
      }
    }
  }
  
  // Settings operations
  Future<void> saveSettings(String key, dynamic value) async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      if (!_webStorage.containsKey(_settingsBoxName)) {
        _webStorage[_settingsBoxName] = <String, dynamic>{};
      }
      (_webStorage[_settingsBoxName] as Map<String, dynamic>)[key] = value;
      return;
    }
    
    if (_settingsBox != null) {
      await _settingsBox!.put(key, value);
    }
  }
  
  dynamic getSettings(String key, {dynamic defaultValue}) {
    if (!_isInitialized) return defaultValue;
    
    if (_isWeb) {
      final settings = _webStorage[_settingsBoxName] as Map<String, dynamic>? ?? {};
      return settings[key] ?? defaultValue;
    }
    
    return _settingsBox?.get(key, defaultValue: defaultValue) ?? defaultValue;
  }
  
  // Get pending sync items
  List<Expense> getPendingSyncExpenses() {
    if (!_isInitialized) return [];
    
    if (_isWeb) {
      final expenses = _webStorage[_expensesBoxName] as List<Expense>? ?? [];
      return expenses.where((e) => e.syncStatus == 1).toList();
    }
    
    return _expensesBox?.values
        .where((expense) => expense.syncStatus == 1)
        .toList() ?? [];
  }
  
  // Transaction operations
  List<Transaction> getAllTransactions() {
    if (!_isInitialized) return [];
    if (_isWeb) return (_webStorage[transactionsBoxName] as List<Transaction>? ?? []).toList();
    return _transactionsBox?.values.toList() ?? [];
  }

  Future<void> saveTransaction(Transaction txn) async {
    if (!_isInitialized) await init();
    if (_isWeb) {
      var list = (_webStorage[transactionsBoxName] as List<Transaction>? ?? []).toList();
      list.removeWhere((t) => t.id == txn.id);
      list.add(txn);
      _webStorage[transactionsBoxName] = list;
      return;
    }
    await _transactionsBox?.put(txn.id, txn);
  }

  Future<void> saveAllTransactions(List<Transaction> txns) async {
    if (!_isInitialized) await init();
    if (_isWeb) {
      _webStorage[transactionsBoxName] = txns;
      return;
    }
    if (_transactionsBox != null) {
      await _transactionsBox!.clear();
      final map = {for (var t in txns) t.id: t};
      await _transactionsBox!.putAll(map);
    }
  }

  Future<void> clearTransactions() async {
    if (!_isInitialized) await init();
    if (_isWeb) {
      _webStorage.remove(transactionsBoxName);
      return;
    }
    await _transactionsBox?.clear();
  }

  // Sync meta operations
  DateTime? getLastSyncTime() {
    if (!_isInitialized) return null;
    if (_isWeb) return _webStorage['lastSyncTime'] as DateTime?;
    final millis = _syncMetaBox?.get('lastSyncTime') as int?;
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> setLastSyncTime(DateTime time) async {
    if (!_isInitialized) await init();
    if (_isWeb) {
      _webStorage['lastSyncTime'] = time;
      return;
    }
    await _syncMetaBox?.put('lastSyncTime', time.millisecondsSinceEpoch);
  }

  Set<String> getProcessedFingerprints() {
    if (!_isInitialized) return {};
    if (_isWeb) return (_webStorage['fingerprints'] as Set<String>?) ?? {};
    final list = _syncMetaBox?.get('fingerprints') as List<dynamic>?;
    return list?.cast<String>().toSet() ?? {};
  }

  Future<void> addFingerprints(Set<String> fps) async {
    if (!_isInitialized) await init();
    final existing = getProcessedFingerprints();
    final merged = existing.union(fps);
    if (_isWeb) {
      _webStorage['fingerprints'] = merged;
      return;
    }
    await _syncMetaBox?.put('fingerprints', merged.toList());
  }

  // Clear all data (for logout)
  Future<void> clearAllData() async {
    if (!_isInitialized) await init();
    
    if (_isWeb) {
      _webStorage.clear();
      return;
    }
    
    if (_userBox != null) await _userBox!.clear();
    if (_groupsBox != null) await _groupsBox!.clear();
    if (_expensesBox != null) await _expensesBox!.clear();
    // Don't clear settings as they may be user preferences
  }
} 