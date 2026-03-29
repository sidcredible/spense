import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../models/group.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';
import 'auth_controller.dart';

class GroupController extends GetxController {
  final _localStorage = LocalStorageService();
  final _supabaseService = SupabaseService();
  final _authController = Get.find<AuthController>();
  final _uuid = const Uuid();
  
  // Observable variables
  final RxList<Group> groups = <Group>[].obs;
  final Rx<Group?> selectedGroup = Rx<Group?>(null);
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  
  @override
  void onInit() {
    super.onInit();
    // Load groups from local storage
    _loadGroupsFromStorage();
    // Fetch groups from Supabase
    fetchGroups();
  }
  
  // Load groups from local storage
  void _loadGroupsFromStorage() {
    final storedGroups = _localStorage.getAllGroups();
    if (storedGroups.isNotEmpty) {
      groups.value = storedGroups;
    }
  }
  
  // Fetch groups from Supabase
  Future<void> fetchGroups() async {
    final userId = _authController.currentUser.value?.id;
    if (userId == null) return;
    
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      final groupsData = await _supabaseService.getUserGroups(userId);
      
      if (groupsData.isNotEmpty) {
        final fetchedGroups = groupsData.map((data) => Group.fromJson(data)).toList();
        
        // Update local storage
        await _localStorage.saveGroups(fetchedGroups);
        
        // Update observable
        groups.value = fetchedGroups;
      }
    } catch (e) {
      errorMessage.value = 'Error fetching groups: $e';
    } finally {
      isLoading.value = false;
    }
  }
  
  // Create a new group
  Future<bool> createGroup(String name, List<String> memberIds, {String? imageUrl}) async {
    final userId = _authController.currentUser.value?.id;
    if (userId == null) {
      errorMessage.value = 'No user logged in';
      return false;
    }
    
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      // Ensure creator is included in members
      if (!memberIds.contains(userId)) {
        memberIds.add(userId);
      }
      
      final now = DateTime.now();
      final group = Group(
        id: _uuid.v4(),
        name: name,
        imageUrl: imageUrl,
        memberIds: memberIds,
        createdByUserId: userId,
        createdAt: now,
        updatedAt: now,
        syncStatus: 1, // Pending sync
      );
      
      // Save to Supabase
      final response = await _supabaseService.createGroup(group.toJson());
      
      if (response != null) {
        // Use the ID from Supabase
        final createdGroup = Group.fromJson(response);
        
        // Save to local storage
        await _localStorage.saveGroup(createdGroup);
        
        // Update observable
        groups.add(createdGroup);
        selectedGroup.value = createdGroup;
        
        return true;
      } else {
        // Failed to create on server, save locally with pending sync
        await _localStorage.saveGroup(group);
        groups.add(group);
        selectedGroup.value = group;
        
        // Will sync later when connectivity restored
        return true;
      }
    } catch (e) {
      errorMessage.value = 'Error creating group: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }
  
  // Add a member to a group
  Future<bool> addGroupMember(String groupId, String memberId) async {
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      // Get current group
      final group = groups.firstWhere((g) => g.id == groupId);
      
      // Check if member already exists
      if (group.memberIds.contains(memberId)) {
        return true; // Member already in group
      }
      
      // Add to backend
      final success = await _supabaseService.addGroupMember(groupId, memberId);
      
      if (success) {
        // Update local model
        final updatedMemberIds = List<String>.from(group.memberIds)..add(memberId);
        final updatedGroup = group.copyWith(
          memberIds: updatedMemberIds,
          updatedAt: DateTime.now(),
        );
        
        // Save to local storage
        await _localStorage.saveGroup(updatedGroup);
        
        // Update observable
        final index = groups.indexWhere((g) => g.id == groupId);
        groups[index] = updatedGroup;
        
        if (selectedGroup.value?.id == groupId) {
          selectedGroup.value = updatedGroup;
        }
      }
      
      return success;
    } catch (e) {
      errorMessage.value = 'Error adding group member: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }
  
  // Select a group
  void selectGroup(String groupId) {
    try {
      final group = groups.firstWhere((g) => g.id == groupId);
      selectedGroup.value = group;
    } catch (e) {
      errorMessage.value = 'Group not found: $e';
    }
  }
  
  // Leave a group
  Future<bool> leaveGroup(String groupId) async {
    final userId = _authController.currentUser.value?.id;
    if (userId == null) {
      errorMessage.value = 'No user logged in';
      return false;
    }
    
    isLoading.value = true;
    errorMessage.value = '';
    
    try {
      // For simplicity, we'll just remove the user from the group
      // In a real app, you might want to handle the case where the user is the creator
      final success = await _supabaseService.addGroupMember(groupId, userId);
      
      if (success) {
        // Remove group from local storage and list
        await _localStorage.deleteGroup(groupId);
        groups.removeWhere((g) => g.id == groupId);
        
        if (selectedGroup.value?.id == groupId) {
          selectedGroup.value = groups.isNotEmpty ? groups.first : null;
        }
      }
      
      return success;
    } catch (e) {
      errorMessage.value = 'Error leaving group: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }
} 