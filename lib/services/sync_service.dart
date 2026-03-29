import 'package:get/get.dart';
import '../models/expense.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';
import '../services/connectivity_service.dart';

class SyncService extends GetxService {
  final _localStorage = LocalStorageService();
  final _supabaseService = SupabaseService();
  final _connectivityService = Get.find<ConnectivityService>();
  
  final RxBool isSyncing = false.obs;
  final RxString syncStatus = ''.obs;
  
  // Worker to watch connectivity changes
  Worker? _connectivityWorker;
  
  Future<SyncService> init() async {
    // Listen to connectivity changes
    _connectivityWorker = ever(_connectivityService.isConnected, (isConnected) {
      if (isConnected) {
        // When connectivity is restored, sync changes
        syncPendingChanges();
      }
    });
    
    return this;
  }
  
  @override
  void onClose() {
    _connectivityWorker?.dispose();
    super.onClose();
  }
  
  // Sync pending changes to the server
  Future<void> syncPendingChanges() async {
    if (!_connectivityService.isConnected.value) {
      syncStatus.value = 'Offline - changes will be synced when connected';
      return;
    }
    
    if (isSyncing.value) {
      return; // Already syncing
    }
    
    isSyncing.value = true;
    syncStatus.value = 'Syncing...';
    
    try {
      // Get pending sync expenses
      final pendingExpenses = _localStorage.getPendingSyncExpenses();
      
      if (pendingExpenses.isEmpty) {
        syncStatus.value = 'All changes synced';
        return;
      }
      
      // Sync expenses
      int syncedCount = 0;
      
      for (var expense in pendingExpenses) {
        // Convert splits to the format expected by the API
        final List<Map<String, dynamic>> splitsData = [];
        expense.splits.forEach((userId, amount) {
          splitsData.add({
            'user_id': userId,
            'amount': amount,
          });
        });
        
        // For new expenses that were created offline
        if (expense.syncStatus == 1 && !expense.isDeleted) {
          final response = await _supabaseService.createExpense(
            expense.toJson(), 
            splitsData,
          );
          
          if (response != null) {
            // Use the server-provided ID
            final serverExpense = Expense.fromJson(response);
            
            // Update local copy with server data and synced status
            final updatedExpense = expense.copyWith(
              id: serverExpense.id,
              syncStatus: 0, // Synced
              updatedAt: DateTime.now(),
            );
            
            await _localStorage.saveExpense(updatedExpense);
            syncedCount++;
          }
        }
        // For deleted expenses
        else if (expense.isDeleted && expense.syncStatus == 1) {
          final success = await _supabaseService.deleteExpense(expense.id);
          
          if (success) {
            // Update local copy with synced status
            final updatedExpense = expense.copyWith(
              syncStatus: 0, // Synced
              updatedAt: DateTime.now(),
            );
            
            await _localStorage.saveExpense(updatedExpense);
            syncedCount++;
          }
        }
      }
      
      syncStatus.value = 'Synced $syncedCount items';
    } catch (e) {
      syncStatus.value = 'Sync failed: $e';
    } finally {
      isSyncing.value = false;
    }
  }
} 