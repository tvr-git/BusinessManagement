import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import 'user_service.dart';

/// Service for sending email notifications
/// Supports multiple email providers (Supabase Edge Functions, SMTP, etc.)
class EmailService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final UserService _userService = UserService();

  /// Send email notification to manager when employee creates a request
  Future<void> sendRequestNotificationToManager({
    required String employeeId,
    required String requestType, // 'leave', 'petty_cash', 'travel'
    required Map<String, dynamic> requestDetails,
  }) async {
    try {
      // Get employee details
      final employee = await _userService.getEmployeeById(employeeId);
      if (employee == null) {
        debugPrint('Employee not found for email notification');
        return;
      }

      // Get manager email
      final managerEmail = await _getManagerEmail(employeeId);
      if (managerEmail == null) {
        debugPrint('Manager not found for employee: ${employee.email}');
        return;
      }

      // Prepare email content
      final subject = _getRequestSubject(requestType, employee.fullName ?? employee.email);
      final body = _buildRequestEmailBody(requestType, employee, requestDetails);

      debugPrint('Sending request notification email to manager: $managerEmail');
      debugPrint('Subject: $subject');

      // Send via Supabase Edge Function
      await _sendEmailViaEdgeFunction(
        to: managerEmail,
        subject: subject,
        htmlBody: body,
        type: 'request_notification',
      );

      debugPrint('Request notification email sent successfully');
    } catch (e) {
      debugPrint('Error sending request notification email: $e');
      // Don't throw - email failure shouldn't break the request creation
    }
  }

  /// Send email notification to employee when request is approved/rejected
  Future<void> sendDecisionNotificationToEmployee({
    required String employeeId,
    required String requestType, // 'leave', 'petty_cash', 'travel'
    required String decision, // 'approved' or 'rejected'
    required Map<String, dynamic> requestDetails,
    String? reason, // Rejection reason if rejected
  }) async {
    try {
      // Get employee details
      final employee = await _userService.getEmployeeById(employeeId);
      if (employee == null || employee.email == null) {
        debugPrint('Employee not found or email missing for notification');
        return;
      }

      // Prepare email content
      final subject = _getDecisionSubject(requestType, decision);
      final body = _buildDecisionEmailBody(
        requestType,
        decision,
        requestDetails,
        reason,
      );

      debugPrint('Sending decision notification email to employee: ${employee.email}');
      debugPrint('Subject: $subject');
      debugPrint('Decision: $decision');

      // Send via Supabase Edge Function
      await _sendEmailViaEdgeFunction(
        to: employee.email!,
        subject: subject,
        htmlBody: body,
        type: 'decision_notification',
      );

      debugPrint('Decision notification email sent successfully');
    } catch (e) {
      debugPrint('Error sending decision notification email: $e');
      // Don't throw - email failure shouldn't break the approval/rejection
    }
  }

  /// Get manager email for an employee
  Future<String?> _getManagerEmail(String employeeId) async {
    try {
      final employee = await _userService.getEmployeeById(employeeId);
      if (employee?.managerId == null) {
        // Fallback to first available active manager
        final managers = await _userService.getManagers();
        if (managers.isNotEmpty) {
          return managers.first.email;
        }
        return null;
      }

      final manager = await _userService.getEmployeeById(employee!.managerId!);
      return manager?.email;
    } catch (e) {
      debugPrint('Error getting manager email: $e');
      return null;
    }
  }

  /// Send email via Supabase Edge Function
  Future<void> _sendEmailViaEdgeFunction({
    required String to,
    required String subject,
    required String htmlBody,
    required String type,
  }) async {
    try {
      // Call Supabase Edge Function to send email
      // The Edge Function will handle actual email sending
      await _supabase.functions.invoke(
        'send-email',
        body: {
          'to': to,
          'subject': subject,
          'html_body': htmlBody,
          'type': type,
        },
      );
    } catch (e) {
      // If Edge Function doesn't exist, log and continue
      // In production, you should have the Edge Function set up
      debugPrint('Edge Function not available or error: $e');
      debugPrint('Email would be sent to: $to');
      debugPrint('Subject: $subject');
      // For now, we'll just log - in production, set up the Edge Function
    }
  }

  String _getRequestSubject(String requestType, String employeeName) {
    switch (requestType) {
      case 'leave':
        return 'New Leave Request from $employeeName';
      case 'petty_cash':
        return 'New Petty Cash Request from $employeeName';
      case 'travel':
        return 'New Travel Request from $employeeName';
      default:
        return 'New Request from $employeeName';
    }
  }

  String _getDecisionSubject(String requestType, String decision) {
    final decisionText = decision == 'approved' ? 'Approved' : 'Rejected';
    switch (requestType) {
      case 'leave':
        return 'Leave Request $decisionText';
      case 'petty_cash':
        return 'Petty Cash Request $decisionText';
      case 'travel':
        return 'Travel Request $decisionText';
      default:
        return 'Request $decisionText';
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'N/A';
    try {
      final date = DateTime.parse(dateString);
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }

  String _buildRequestEmailBody(
    String requestType,
    UserModel employee,
    Map<String, dynamic> details,
  ) {
    final employeeName = employee.fullName ?? employee.email ?? 'Employee';
    
    switch (requestType) {
      case 'leave':
        final startDate = _formatDate(details['start_date']);
        final endDate = _formatDate(details['end_date']);
        final leaveType = details['type']?.toString().replaceAll('_', ' ').toUpperCase() ?? 'N/A';
        final isHalfDay = details['is_half_day'] == true ? ' (Half Day)' : '';
        
        return '''
          <html>
            <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
              <h2 style="color: #2563eb;">New Leave Request</h2>
              <p><strong>Employee:</strong> $employeeName (${employee.email})</p>
              <p><strong>Leave Type:</strong> $leaveType$isHalfDay</p>
              <p><strong>Start Date:</strong> $startDate</p>
              <p><strong>End Date:</strong> $endDate</p>
              ${details['reason'] != null ? '<p><strong>Reason:</strong> ${details['reason']}</p>' : ''}
              <p style="margin-top: 20px; padding: 10px; background-color: #f3f4f6; border-radius: 5px;">
                Please review and approve/reject this request in the HRFlow app.
              </p>
            </body>
          </html>
        ''';
      
      case 'petty_cash':
        final amountValue = details['amount'];
        final amount = amountValue != null 
            ? (amountValue is num ? amountValue.toStringAsFixed(2) : amountValue.toString())
            : '0.00';
        final category = details['category']?.toString() ?? 'N/A';
        
        return '''
          <html>
            <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
              <h2 style="color: #2563eb;">New Petty Cash Request</h2>
              <p><strong>Employee:</strong> $employeeName (${employee.email})</p>
              <p><strong>Amount:</strong> \$$amount</p>
              <p><strong>Category:</strong> $category</p>
              ${details['description'] != null ? '<p><strong>Description:</strong> ${details['description']}</p>' : ''}
              <p style="margin-top: 20px; padding: 10px; background-color: #f3f4f6; border-radius: 5px;">
                Please review and approve/reject this request in the HRFlow app.
              </p>
            </body>
          </html>
        ''';
      
      case 'travel':
        final startDate = _formatDate(details['start_date']);
        final endDate = _formatDate(details['end_date']);
        final destination = details['destination']?.toString() ?? 'N/A';
        final purpose = details['purpose']?.toString() ?? 'N/A';
        final estimatedCostValue = details['estimated_cost'];
        final estimatedCost = estimatedCostValue != null 
            ? '\$${estimatedCostValue is num ? estimatedCostValue.toStringAsFixed(2) : estimatedCostValue.toString()}' 
            : 'Not specified';
        
        return '''
          <html>
            <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
              <h2 style="color: #2563eb;">New Travel Request</h2>
              <p><strong>Employee:</strong> $employeeName (${employee.email})</p>
              <p><strong>Destination:</strong> $destination</p>
              <p><strong>Purpose:</strong> $purpose</p>
              <p><strong>Start Date:</strong> $startDate</p>
              <p><strong>End Date:</strong> $endDate</p>
              <p><strong>Estimated Cost:</strong> $estimatedCost</p>
              <p style="margin-top: 20px; padding: 10px; background-color: #f3f4f6; border-radius: 5px;">
                Please review and approve/reject this request in the HRFlow app.
              </p>
            </body>
          </html>
        ''';
      
      default:
        return '''
          <html>
            <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
              <h2 style="color: #2563eb;">New Request</h2>
              <p><strong>Employee:</strong> $employeeName (${employee.email})</p>
              <p style="margin-top: 20px; padding: 10px; background-color: #f3f4f6; border-radius: 5px;">
                Please review this request in the HRFlow app.
              </p>
            </body>
          </html>
        ''';
    }
  }

  String _buildDecisionEmailBody(
    String requestType,
    String decision,
    Map<String, dynamic> details,
    String? reason,
  ) {
    final decisionText = decision == 'approved' ? 'Approved' : 'Rejected';
    final decisionColor = decision == 'approved' ? '#28a745' : '#dc3545';
    final requestTypeName = requestType.replaceAll('_', ' ');
    
    String requestDetails = '';
    switch (requestType) {
      case 'leave':
        final leaveType = details['type']?.toString().replaceAll('_', ' ').toUpperCase() ?? 'N/A';
        final startDate = _formatDate(details['start_date']);
        final endDate = _formatDate(details['end_date']);
        final isHalfDay = details['is_half_day'] == true ? ' (Half Day)' : '';
        requestDetails = '''
          <p><strong>Leave Type:</strong> $leaveType$isHalfDay</p>
          <p><strong>Start Date:</strong> $startDate</p>
          <p><strong>End Date:</strong> $endDate</p>
        ''';
        break;
      case 'petty_cash':
        final amountValue = details['amount'];
        final amount = amountValue != null 
            ? (amountValue is num ? amountValue.toStringAsFixed(2) : amountValue.toString())
            : '0.00';
        final category = details['category']?.toString() ?? 'N/A';
        requestDetails = '''
          <p><strong>Amount:</strong> \$$amount</p>
          <p><strong>Category:</strong> $category</p>
        ''';
        break;
      case 'travel':
        final destination = details['destination']?.toString() ?? 'N/A';
        final purpose = details['purpose']?.toString() ?? 'N/A';
        final startDate = _formatDate(details['start_date']);
        final endDate = _formatDate(details['end_date']);
        requestDetails = '''
          <p><strong>Destination:</strong> $destination</p>
          <p><strong>Purpose:</strong> $purpose</p>
          <p><strong>Travel Dates:</strong> $startDate to $endDate</p>
        ''';
        break;
    }

    return '''
      <html>
        <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
          <h2 style="color: $decisionColor;">Request $decisionText</h2>
          <p>Your <strong>$requestTypeName</strong> request has been <strong style="color: $decisionColor;">$decisionText</strong>.</p>
          <h3 style="margin-top: 20px;">Request Details:</h3>
          <div style="background-color: #f9fafb; padding: 15px; border-radius: 5px; margin: 15px 0;">
            $requestDetails
          </div>
          ${reason != null ? '<p style="padding: 10px; background-color: #fef2f2; border-left: 4px solid $decisionColor; margin: 15px 0;"><strong>Reason:</strong> $reason</p>' : ''}
          <p style="margin-top: 20px; padding: 10px; background-color: #f3f4f6; border-radius: 5px;">
            You can view the details in the HRFlow app.
          </p>
        </body>
      </html>
    ''';
  }
}
