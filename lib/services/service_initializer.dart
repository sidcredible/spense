import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/group_controller.dart';
import '../controllers/expense_controller.dart';
import '../services/local_storage_service.dart';
import '../services/connectivity_service.dart';
import '../services/sync_service.dart';

class ServiceInitializer {
  static Future<void> init() async {
    // Initialize local storage first
    final localStorage = LocalStorageService();
    await localStorage.init();
    
    // Initialize services
    await Get.putAsync(() => ConnectivityService().init());
    
    // Register controllers
    Get.put(AuthController());
    Get.put(GroupController());
    Get.put(ExpenseController());
    
    // Initialize sync service (after other controllers)
    await Get.putAsync(() => SyncService().init());
  }
} 