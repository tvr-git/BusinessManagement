import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class TeamService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get all team members under a manager
  Future<List<UserModel>> getTeamMembers(String managerId) async {
    final response = await _supabase
        .from('employees')
        .select()
        .eq('manager_id', managerId)
        .order('full_name', ascending: true);

    return (response as List)
        .map((json) => UserModel.fromJson(json))
        .toList();
  }

  /// Get the manager of an employee
  Future<UserModel?> getManager(String employeeId) async {
    try {
      final employee = await _supabase
          .from('employees')
          .select()
          .eq('id', employeeId)
          .single();

      final managerId = employee['manager_id'] as String?;
      if (managerId == null) return null;

      final manager = await _supabase
          .from('employees')
          .select()
          .eq('id', managerId)
          .single();

      return UserModel.fromJson(manager);
    } catch (e) {
      return null;
    }
  }

  /// Get all managers (for admin to assign employees)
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

  /// Assign an employee to a manager (team)
  Future<void> assignEmployeeToManager(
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
    
    // If assigning to a manager and employee is pending approval, create approval record
    if (managerId != null) {
      try {
        // Check if employee is pending approval
        final employee = await _supabase
            .from('employees')
            .select('account_status')
            .eq('id', employeeId)
            .single();
        
        if (employee['account_status'] == 'pending_approval') {
          // Check if pending_approval record already exists
          final existingApproval = await _supabase
              .from('pending_approvals')
              .select('id')
              .eq('employee_id', employeeId)
              .eq('status', 'pending')
              .maybeSingle();
          
          if (existingApproval == null) {
            // Create pending approval record
            await _supabase.from('pending_approvals').insert({
              'employee_id': employeeId,
              'manager_id': managerId,
              'status': 'pending',
              'requested_at': DateTime.now().toIso8601String(),
            });
          } else {
            // Update existing approval record with new manager
            await _supabase
                .from('pending_approvals')
                .update({
                  'manager_id': managerId,
                })
                .eq('id', existingApproval['id']);
          }
        }
      } catch (e) {
        debugPrint('Error creating approval record: $e');
        // Don't fail the assignment if approval record creation fails
      }
    }
  }

  /// Get all teams (for admin view)
  Future<Map<String, List<UserModel>>> getAllTeams() async {
    final managers = await getManagers();
    final teams = <String, List<UserModel>>{};

    for (var manager in managers) {
      final teamMembers = await getTeamMembers(manager.id);
      teams[manager.id] = teamMembers;
    }

    return teams;
  }

  /// Get team hierarchy (manager and all their team members)
  Future<Map<String, dynamic>> getTeamHierarchy(String managerId) async {
    final manager = await _supabase
        .from('employees')
        .select()
        .eq('id', managerId)
        .single();

    final teamMembers = await getTeamMembers(managerId);

    return {
      'manager': UserModel.fromJson(manager),
      'teamMembers': teamMembers,
      'teamSize': teamMembers.length,
    };
  }

  /// Get employees without managers (unassigned) - only active employees
  Future<List<UserModel>> getUnassignedEmployees() async {
    // Get all active employees and filter for those without manager_id
    final response = await _supabase
        .from('employees')
        .select()
        .eq('role', 'employee')
        .eq('account_status', 'active')  // Only show active employees
        .order('full_name', ascending: true);

    final allEmployees = (response as List)
        .map((json) => UserModel.fromJson(json))
        .toList();

    // Filter for unassigned employees (manager_id is null)
    return allEmployees.where((e) => e.managerId == null).toList();
  }
}
