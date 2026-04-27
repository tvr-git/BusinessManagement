import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class UserService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<UserModel>> getEmployees() async {
    final response = await _supabase
        .from('employees')
        .select()
        .order('full_name', ascending: true);

    return (response as List)
        .map((json) => UserModel.fromJson(json))
        .toList();
  }

  Future<UserModel?> getEmployeeById(String userId) async {
    try {
      debugPrint('Loading employee by ID: $userId');
      final response = await _supabase
          .from('employees')
          .select()
          .eq('id', userId)
          .single();

      final user = UserModel.fromJson(response);
      debugPrint('Loaded user: ${user.fullName ?? user.email ?? "No name"} (ID: $userId)');
      return user;
    } on PostgrestException catch (e) {
      debugPrint('PostgrestException loading employee $userId: ${e.message} (code: ${e.code})');
      if (e.code == 'PGRST116') {
        debugPrint('Employee not found: $userId');
      } else if (e.code == '42501') {
        debugPrint('Permission denied: Cannot read employee $userId (RLS policy violation)');
      }
      return null;
    } catch (e) {
      debugPrint('Error loading employee $userId: $e');
      return null;
    }
  }

  /// Get employees by manager (team members)
  Future<List<UserModel>> getEmployeesByManager(String managerId) async {
    final response = await _supabase
        .from('employees')
        .select()
        .eq('manager_id', managerId)
        .order('full_name', ascending: true);

    return (response as List)
        .map((json) => UserModel.fromJson(json))
        .toList();
  }

  /// Get all managers
  Future<List<UserModel>> getManagers() async {
    // Get managers and admins using OR query
    final response = await _supabase
        .from('employees')
        .select()
        .or('role.eq.manager,role.eq.admin')
        .order('full_name', ascending: true);

    return (response as List)
        .map((json) => UserModel.fromJson(json))
        .toList();
  }

  /// Update employee's manager assignment
  Future<void> updateEmployeeManager(
    String employeeId,
    String? managerId, {
    String? teamName,
  }) async {
    final updateData = <String, dynamic>{
      'manager_id': managerId,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (teamName != null) {
      updateData['team_name'] = teamName;
    }

    await _supabase
        .from('employees')
        .update(updateData)
        .eq('id', employeeId);
  }
}
