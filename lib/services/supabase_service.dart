import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'dart:typed_data';
import 'dart:io' if (dart.library.html) 'dart:html' as html;
import 'dart:io' as io;

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;
  
  // User Operations
  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final response = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();
      
      return response;
    } catch (e) {
      print('Error fetching user profile: $e');
      return null;
    }
  }
  
  Future<bool> updateUserProfile(String userId, Map<String, dynamic> data) async {
    try {
      await _client
          .from('profiles')
          .update(data)
          .eq('id', userId);
      
      return true;
    } catch (e) {
      print('Error updating user profile: $e');
      return false;
    }
  }
  
  // Group Operations
  Future<List<Map<String, dynamic>>> getUserGroups(String userId) async {
    try {
      final response = await _client
          .from('group_members')
          .select('group:groups(*)')
          .eq('user_id', userId)
          .eq('groups.is_deleted', false);
      
      // Extract groups from the response
      List<Map<String, dynamic>> groups = [];
      for (var item in response) {
        groups.add(item['group']);
      }
      
      return groups;
    } catch (e) {
      print('Error fetching user groups: $e');
      return [];
    }
  }
  
  Future<Map<String, dynamic>?> createGroup(Map<String, dynamic> groupData) async {
    try {
      final response = await _client
          .from('groups')
          .insert(groupData)
          .select()
          .single();
      
      return response;
    } catch (e) {
      print('Error creating group: $e');
      return null;
    }
  }
  
  Future<bool> addGroupMember(String groupId, String userId) async {
    try {
      await _client
          .from('group_members')
          .insert({
            'group_id': groupId,
            'user_id': userId,
            'joined_at': DateTime.now().toIso8601String(),
          });
      
      return true;
    } catch (e) {
      print('Error adding group member: $e');
      return false;
    }
  }
  
  // Expense Operations
  Future<List<Map<String, dynamic>>> getGroupExpenses(String groupId) async {
    try {
      final response = await _client
          .from('expenses')
          .select('*, expense_splits(*)')
          .eq('group_id', groupId)
          .eq('is_deleted', false)
          .order('date', ascending: false);
      
      return response;
    } catch (e) {
      print('Error fetching group expenses: $e');
      return [];
    }
  }
  
  Future<Map<String, dynamic>?> createExpense(
      Map<String, dynamic> expenseData, 
      List<Map<String, dynamic>> splits
  ) async {
    try {
      // Start a transaction
      final response = await _client
          .rpc('create_expense_with_splits', 
               params: {
                 'expense_data': expenseData,
                 'splits_data': splits,
               });
      
      return response;
    } catch (e) {
      print('Error creating expense: $e');
      return null;
    }
  }
  
  Future<bool> updateExpense(
      String expenseId, 
      Map<String, dynamic> expenseData, 
      List<Map<String, dynamic>> splits
  ) async {
    try {
      // Start a transaction
      await _client
          .rpc('update_expense_with_splits', 
               params: {
                 'expense_id': expenseId,
                 'expense_data': expenseData,
                 'splits_data': splits,
               });
      
      return true;
    } catch (e) {
      print('Error updating expense: $e');
      return false;
    }
  }
  
  Future<bool> deleteExpense(String expenseId) async {
    try {
      await _client
          .from('expenses')
          .update({'is_deleted': true})
          .eq('id', expenseId);
      
      return true;
    } catch (e) {
      print('Error deleting expense: $e');
      return false;
    }
  }
  
  // Settlement Operations
  Future<bool> createSettlement(Map<String, dynamic> settlementData) async {
    try {
      await _client
          .from('settlements')
          .insert(settlementData);
      
      return true;
    } catch (e) {
      print('Error creating settlement: $e');
      return false;
    }
  }
  
  // User Search
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      final response = await _client
          .from('profiles')
          .select()
          .or('name.ilike.%$query%, email.ilike.%$query%, phone.ilike.%$query%')
          .limit(20);
      
      return response;
    } catch (e) {
      print('Error searching users: $e');
      return [];
    }
  }
  
  // File Storage Operations
  Future<String?> uploadReceiptImage(String filePath, String fileName) async {
    try {
      final fileExtension = fileName.split('.').last;
      final newFileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExtension';
      final String mimeType = 'image/${fileExtension.toLowerCase()}';
      
      if (kIsWeb) {
        // In web, we can't use File, so this is only a stub implementation
        // In a real app, you would handle this differently
        print('Web file upload not implemented in demo');
        
        // Return a placeholder URL for demo purposes
        return 'https://placeholder.com/receipt_image.jpg';
      } else {
        // For mobile platforms
        final file = io.File(filePath);
        final bytes = await file.readAsBytes();
        
        await _client
            .storage
            .from('receipts')
            .uploadBinary('receipts/$newFileName', bytes, fileOptions: FileOptions(
              contentType: mimeType
            ));
        
        final url = _client
            .storage
            .from('receipts')
            .getPublicUrl('receipts/$newFileName');
        
        return url;
      }
    } catch (e) {
      print('Error uploading receipt image: $e');
      return null;
    }
  }
} 