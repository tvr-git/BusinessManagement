import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ApprovalService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get manager email for approval notification
  Future<String?> getManagerEmailForApproval(String employeeId) async {
    try {
      // First check if employee has a manager assigned
      final employee = await _supabase
          .from('employees')
          .select('manager_id')
          .eq('id', employeeId)
          .single();

      final managerId = employee['manager_id'] as String?;

      if (managerId != null) {
        // Get manager email
        final manager = await _supabase
            .from('employees')
            .select('email')
            .eq('id', managerId)
            .single();
        return manager['email'] as String?;
      } else {
        // If no manager assigned, get default manager (first manager/admin)
        final manager = await _supabase
            .from('employees')
            .select('email')
            .or('role.eq.manager,role.eq.admin')
            .eq('account_status', 'active')
            .order('created_at', ascending: true)
            .limit(1)
            .single();
        return manager['email'] as String?;
      }
    } catch (e) {
      debugPrint('Error getting manager email: $e');
      return null;
    }
  }

  /// Send email notification to manager (via Supabase Edge Function or email service)
  Future<void> sendApprovalNotification({
    required String employeeId,
    required String employeeEmail,
    required String employeeName,
  }) async {
    try {
      final managerEmail = await getManagerEmailForApproval(employeeId);
      
      if (managerEmail == null) {
        debugPrint('No manager found for approval notification');
        return;
      }

      // Create pending approval record
      final managerId = await _getManagerId(managerEmail);
      if (managerId == null) {
        throw Exception('No manager ID found for approval notification.');
      }

      await _supabase.from('pending_approvals').insert({
        'employee_id': employeeId,
        'manager_id': managerId,
        'status': 'pending',
        'requested_at': DateTime.now().toIso8601String(),
      });

      // Send email via Supabase Edge Function or email service
      // For now, we'll use Supabase's built-in email functionality
      // In production, you might want to use an Edge Function or external email service
      debugPrint('Sending approval notification to: $managerEmail');
      debugPrint('Employee: $employeeName ($employeeEmail) is waiting for approval');

      // Note: In production, you would call a Supabase Edge Function here
      // Example: await _supabase.functions.invoke('send-approval-email', body: {...})
    } catch (e) {
      debugPrint('Error sending approval notification: $e');
    }
  }

  Future<String?> _getManagerId(String managerEmail) async {
    try {
      final manager = await _supabase
          .from('employees')
          .select('id')
          .eq('email', managerEmail)
          .single();
      return manager['id'] as String?;
    } catch (e) {
      return null;
    }
  }

  /// Get pending approvals for a manager
  Future<List<Map<String, dynamic>>> getPendingApprovals(String managerId) async {
    final response = await _supabase
        .from('pending_approvals')
        .select('''
          *,
          employee:employees!pending_approvals_employee_id_fkey(*)
        ''')
        .eq('manager_id', managerId)
        .eq('status', 'pending')
        .order('requested_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Approve employee account
  Future<void> approveEmployee(String approvalId, String employeeId) async {
    // Update employee status from pending only
    final employeeUpdate = await _supabase
        .from('employees')
        .update({
          'account_status': 'active',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', employeeId)
        .eq('account_status', 'pending_approval')
        .select('id');

    if (employeeUpdate.isEmpty) {
      throw Exception('Employee account is already processed or not accessible.');
    }

    // Update pending approval record from pending only
    final approvalUpdate = await _supabase
        .from('pending_approvals')
        .update({
          'status': 'approved',
          'approved_at': DateTime.now().toIso8601String(),
        })
        .eq('id', approvalId)
        .eq('status', 'pending')
        .select('id');

    if (approvalUpdate.isEmpty) {
      throw Exception('Approval record is already processed or not accessible.');
    }
  }

  /// Reject employee account
  Future<void> rejectEmployee(
    String approvalId,
    String employeeId,
    String reason,
  ) async {
    // Update employee status from pending only
    final employeeUpdate = await _supabase
        .from('employees')
        .update({
          'account_status': 'rejected',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', employeeId)
        .eq('account_status', 'pending_approval')
        .select('id');

    if (employeeUpdate.isEmpty) {
      throw Exception('Employee account is already processed or not accessible.');
    }

    // Update pending approval record from pending only
    final approvalUpdate = await _supabase
        .from('pending_approvals')
        .update({
          'status': 'rejected',
          'rejected_at': DateTime.now().toIso8601String(),
          'rejection_reason': reason,
        })
        .eq('id', approvalId)
        .eq('status', 'pending')
        .select('id');

    if (approvalUpdate.isEmpty) {
      throw Exception('Approval record is already processed or not accessible.');
    }
  }
}
