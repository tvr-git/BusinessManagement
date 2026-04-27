import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/leave_model.dart';
import 'email_service.dart';

class LeaveService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<LeaveModel>> getUserLeaves(String userId) async {
    final response = await _supabase
        .from('leaves')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => LeaveModel.fromJson(json))
        .toList();
  }

  Future<LeaveBalance?> getLeaveBalance(String userId) async {
    try {
      final response = await _supabase
          .from('leave_balances')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) {
        // No leave balance record exists, return null
        // The UI will handle showing default/empty balance
        debugPrint('No leave balance record found for user: $userId');
        return null;
      }

      return LeaveBalance.fromJson(response);
    } catch (e) {
      debugPrint('Error fetching leave balance: $e');
      // Return null on error, UI will handle gracefully
      return null;
    }
  }

  Future<LeaveModel> createLeaveRequest(LeaveModel leave) async {
    try {
      debugPrint('Inserting leave request: ${leave.toJson()}');
      
      final response = await _supabase
          .from('leaves')
          .insert(leave.toJson())
          .select();

      debugPrint('Insert response: $response');

      if (response == null || (response as List).isEmpty) {
        throw Exception('No data returned from insert');
      }

      final createdLeave = LeaveModel.fromJson((response as List).first);

      // Send email notification to manager
      try {
        final emailService = EmailService();
        await emailService.sendRequestNotificationToManager(
          employeeId: leave.userId,
          requestType: 'leave',
          requestDetails: {
            'type': leave.type.name,
            'start_date': leave.startDate.toIso8601String(),
            'end_date': leave.endDate.toIso8601String(),
            'is_half_day': leave.isHalfDay,
            'reason': leave.reason,
          },
        );
      } catch (e) {
        debugPrint('Error sending email notification: $e');
        // Don't fail the request creation if email fails
      }

      return createdLeave;
    } catch (e) {
      debugPrint('Error in createLeaveRequest: $e');
      rethrow;
    }
  }

  Future<int> getPendingLeavesCount(String userId) async {
    final response = await _supabase
        .from('leaves')
        .select('id')
        .eq('user_id', userId)
        .eq('status', 'pending');

    return (response as List).length;
  }

  Future<List<LeaveModel>> getPendingLeaves() async {
    final response = await _supabase
        .from('leaves')
        .select()
        .eq('status', 'pending')
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => LeaveModel.fromJson(json))
        .toList();
  }

  /// Get pending leaves for a manager's team
  Future<List<LeaveModel>> getPendingTeamLeaves(String managerId) async {
    // Get team member IDs
    final teamMembers = await _supabase
        .from('employees')
        .select('id')
        .eq('manager_id', managerId);

    if (teamMembers.isEmpty || (teamMembers as List).isEmpty) return [];

    final teamMemberIds = (teamMembers as List)
        .map((e) => e['id'] as String)
        .toList();

    if (teamMemberIds.isEmpty) return [];

    // Build OR query for multiple user IDs
    final conditions = teamMemberIds.map((id) => 'user_id.eq.$id').join(',');
    
    // Get pending leaves from team members
    final response = await _supabase
        .from('leaves')
        .select()
        .or(conditions)
        .eq('status', 'pending')
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => LeaveModel.fromJson(json))
        .toList();
  }

  /// Get all leaves for a manager's team
  Future<List<LeaveModel>> getTeamLeaves(String managerId) async {
    // Get team member IDs
    final teamMembers = await _supabase
        .from('employees')
        .select('id')
        .eq('manager_id', managerId);

    if (teamMembers.isEmpty || (teamMembers as List).isEmpty) return [];

    final teamMemberIds = (teamMembers as List)
        .map((e) => e['id'] as String)
        .toList();

    if (teamMemberIds.isEmpty) return [];

    // Build OR query for multiple user IDs
    final conditions = teamMemberIds.map((id) => 'user_id.eq.$id').join(',');
    
    // Get all leaves from team members
    final response = await _supabase
        .from('leaves')
        .select()
        .or(conditions)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => LeaveModel.fromJson(json))
        .toList();
  }

  Future<void> updateLeaveStatus(
    String leaveId,
    LeaveStatus status, {
    String? approvedBy,
    String? rejectedBy,
    String? rejectionReason,
  }) async {
    // Get leave details before updating
    final leaveResponse = await _supabase
        .from('leaves')
        .select()
        .eq('id', leaveId)
        .single();
    
    final leave = LeaveModel.fromJson(leaveResponse);

    final updateData = {
      'status': status.name,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (status == LeaveStatus.approved && approvedBy != null) {
      updateData['approved_by'] = approvedBy;
      updateData['approved_at'] = DateTime.now().toIso8601String();
    }

    if (status == LeaveStatus.rejected && rejectedBy != null) {
      updateData['rejected_by'] = rejectedBy;
      updateData['rejected_at'] = DateTime.now().toIso8601String();
      if (rejectionReason != null) {
        updateData['rejection_reason'] = rejectionReason;
      }
    }

    final updateResponse = await _supabase
        .from('leaves')
        .update(updateData)
        .eq('id', leaveId)
        .eq('status', 'pending')
        .select('id');

    if ((updateResponse as List).isEmpty) {
      throw Exception('Leave request is already processed or not accessible.');
    }

    // Send email notification to employee
    try {
      final emailService = EmailService();
      if (status == LeaveStatus.approved) {
        await emailService.sendDecisionNotificationToEmployee(
          employeeId: leave.userId,
          requestType: 'leave',
          decision: 'approved',
          requestDetails: {
            'type': leave.type.name,
            'start_date': leave.startDate.toIso8601String(),
            'end_date': leave.endDate.toIso8601String(),
            'is_half_day': leave.isHalfDay,
            'reason': leave.reason,
          },
        );
      } else if (status == LeaveStatus.rejected) {
        await emailService.sendDecisionNotificationToEmployee(
          employeeId: leave.userId,
          requestType: 'leave',
          decision: 'rejected',
          requestDetails: {
            'type': leave.type.name,
            'start_date': leave.startDate.toIso8601String(),
            'end_date': leave.endDate.toIso8601String(),
            'is_half_day': leave.isHalfDay,
            'reason': leave.reason,
          },
          reason: rejectionReason,
        );
      }
    } catch (e) {
      debugPrint('Error sending decision email: $e');
      // Don't fail the status update if email fails
    }
  }
}
