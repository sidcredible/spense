import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../models/expense.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';
import 'auth_controller.dart';
import 'group_controller.dart';

class ExpenseController extends GetxController {
  final _localStorage = LocalStorageService();
  final _supabaseService = SupabaseService();
  final _authController = Get.find<AuthController>();
  final _groupController = Get.find<GroupController>();
  final _uuid = const Uuid();
  
  // Observable variables
  final RxList<Expense> expenses = <Expense>[].obs;
  final RxList<Expense> groupExpenses = <Expense>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  
  @override
  void onInit() {
    super.onInit();
    // Load expenses from local storage
    _loadExpensesFromStorage();
    
    // Listen to group selection changes to update group expenses
    ever(_groupController.selectedGroup, (group) {
      if (group != null) {
        _updateGroupExpenses(group.id);
      } else {
        groupExpenses.clear();
      }
    });
  }
  
  // Load expenses from local storage
  void _loadExpensesFromStorage() {
    final storedExpenses = _localStorage.getAllExpenses();
    if (storedExpenses.isNotEmpty) {
      expenses.value = storedExpenses;
      
      // Update group expenses if a group is selected
      final selectedGroupId = _groupController.selectedGroup.value?.id;
      if (selectedGroupId != null) {
        _updateGroupExpenses(selectedGroupId);
      }
    }
  }
  
  // Update expenses for the selected group
  void _updateGroupExpenses(String groupId) {
    groupExpenses.value = expenses
        .where((expense) => expense.groupId == groupId && !expense.isDeleted)
        .toList();
    
    // Sort by date descending
    groupExpenses.sort((a, b) => b.date.compareTo(a.date));
  }
  
  // Fetch expenses for the current group
  Future<void> fetchExpensesForGroup(String groupId) async {
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      final expensesData = await _supabaseService.getGroupExpenses(groupId);
      
      if (expensesData.isNotEmpty) {
        final fetchedExpenses = expensesData.map((data) => Expense.fromJson(data)).toList();
        
        // Update local storage (only for this group)
        final currentExpenses = _localStorage.getAllExpenses();
        final filteredExpenses = currentExpenses.where((e) => e.groupId != groupId).toList();
        filteredExpenses.addAll(fetchedExpenses);
        
        await _localStorage.saveExpenses(filteredExpenses);
        
        // Update observable
        expenses.value = filteredExpenses;
        _updateGroupExpenses(groupId);
      }
    } catch (e) {
      errorMessage.value = 'Error fetching expenses: $e';
    } finally {
      isLoading.value = false;
    }
  }
  
  // Calculate balances for the current group
  Map<String, double> calculateGroupBalances(String groupId) {
    final Map<String, double> balances = {};
    
    for (final expense in groupExpenses) {
      // Add what the payer paid
      final paidByUserId = expense.paidByUserId;
      balances[paidByUserId] = (balances[paidByUserId] ?? 0) + expense.amount;
      
      // Subtract what each person owes
      expense.splits.forEach((userId, amount) {
        balances[userId] = (balances[userId] ?? 0) - amount;
      });
    }
    
    return balances;
  }
  
  // Create a new expense
  Future<bool> createExpense({
    required String description,
    required double amount,
    required DateTime date,
    required String categoryId,
    required String groupId,
    required String paidByUserId,
    required Map<String, double> splits,
    String? imageUrl,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      final now = DateTime.now();
      final expense = Expense(
        id: _uuid.v4(),
        description: description,
        amount: amount,
        date: date,
        categoryId: categoryId,
        groupId: groupId,
        paidByUserId: paidByUserId,
        splits: splits,
        imageUrl: imageUrl,
        createdAt: now,
        updatedAt: now,
        syncStatus: 1, // Pending sync
      );
      
      // Create in Supabase
      // Convert splits to the format expected by the API
      final List<Map<String, dynamic>> splitsData = [];
      splits.forEach((userId, amount) {
        splitsData.add({
          'user_id': userId,
          'amount': amount,
        });
      });
      
      final response = await _supabaseService.createExpense(
        expense.toJson(), 
        splitsData,
      );
      
      Expense finalExpense;
      
      if (response != null) {
        // Use the ID from Supabase
        finalExpense = Expense.fromJson(response);
      } else {
        // Failed to create on server, use the local expense
        finalExpense = expense;
      }
      
      // Save to local storage
      await _localStorage.saveExpense(finalExpense);
      
      // Update observable
      expenses.add(finalExpense);
      if (finalExpense.groupId == _groupController.selectedGroup.value?.id) {
        groupExpenses.add(finalExpense);
        // Sort by date
        groupExpenses.sort((a, b) => b.date.compareTo(a.date));
      }
      
      return true;
    } catch (e) {
      errorMessage.value = 'Error creating expense: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }
  
  // Delete an expense
  Future<bool> deleteExpense(String expenseId) async {
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      // Mark as deleted in backend
      final success = await _supabaseService.deleteExpense(expenseId);
      
      // Update local storage and observables
      final expense = _localStorage.getExpense(expenseId);
      if (expense != null) {
        final updatedExpense = expense.copyWith(
          isDeleted: true,
          updatedAt: DateTime.now(),
          syncStatus: success ? 0 : 1, // 0: synced, 1: pending sync
        );
        
        await _localStorage.saveExpense(updatedExpense);
        
        // Update observable
        final index = expenses.indexWhere((e) => e.id == expenseId);
        if (index >= 0) {
          expenses[index] = updatedExpense;
        }
        
        // Remove from group expenses if it's in the current group
        groupExpenses.removeWhere((e) => e.id == expenseId);
      }
      
      return true;
    } catch (e) {
      errorMessage.value = 'Error deleting expense: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }
  
  // Simplify debts algorithm (Greedy approach)
  List<Map<String, dynamic>> simplifyDebts(String groupId) {
    final balances = calculateGroupBalances(groupId);
    final List<Map<String, dynamic>> transactions = [];
    
    // Convert balances to list of (userId, balance) pairs
    final List<Map<String, dynamic>> balancesList = [];
    balances.forEach((userId, balance) {
      balancesList.add({'userId': userId, 'balance': balance});
    });
    
    // Sort by balance (ascending for debtors, descending for creditors)
    balancesList.sort((a, b) => a['balance'].compareTo(b['balance']));
    
    int i = 0; // index of person who owes money (negative balance)
    int j = balancesList.length - 1; // index of person who is owed money (positive balance)
    
    while (i < j) {
      final debtor = balancesList[i];
      final creditor = balancesList[j];
      
      // Skip users with zero balance
      if (debtor['balance'] == 0) {
        i++;
        continue;
      }
      if (creditor['balance'] == 0) {
        j--;
        continue;
      }
      
      // Calculate the amount to transfer
      double amount = min(-debtor['balance'], creditor['balance']);
      
      // Add transaction
      if (amount > 0) {
        transactions.add({
          'from': debtor['userId'],
          'to': creditor['userId'],
          'amount': amount,
        });
      }
      
      // Update balances
      debtor['balance'] += amount;
      creditor['balance'] -= amount;
      
      // Move to next user if balance is settled
      if (debtor['balance'] == 0) i++;
      if (creditor['balance'] == 0) j--;
    }
    
    return transactions;
  }
  
  // Helper function to find the minimum of two values
  double min(double a, double b) {
    return a < b ? a : b;
  }
} 