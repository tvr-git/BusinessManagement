import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/petty_cash_model.dart';
import 'email_service.dart';

class PettyCashService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get all petty cash requests for the current user
  Future<List<PettyCashModel>> getUserRequests(String userId) async {
    try {
      final response = await _supabase
          .from('petty_cash')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => PettyCashModel.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('Error fetching user petty cash requests: $e');
      rethrow;
    }
  }

  /// Get pending requests for managers/admins (team requests)
  /// RLS policies automatically filter to show only team member requests
  Future<List<PettyCashModel>> getPendingRequests() async {
    try {
      debugPrint('Fetching pending petty cash requests...');
      debugPrint('Current auth user: ${_supabase.auth.currentUser?.id}');
      
      // Query all fields needed for PettyCashModel
      final response = await _supabase
          .from('petty_cash')
          .select()
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      debugPrint('Raw response type: ${response.runtimeType}');
      debugPrint('Raw response: $response');
      
      if (response == null) {
        debugPrint('Response is null!');
        return [];
      }

      final requests = (response as List)
          .map((json) {
            try {
              return PettyCashModel.fromJson(json);
            } catch (e) {
              debugPrint('Error parsing request: $e');
              debugPrint('JSON: $json');
              rethrow;
            }
          })
          .toList();
      
      debugPrint('Found ${requests.length} pending petty cash requests');
      for (var req in requests) {
        debugPrint('Request: ${req.id}, User: ${req.userId}, Amount: ${req.amount}, Category: ${req.category}');
      }
      
      return requests;
    } on PostgrestException catch (e) {
      debugPrint('PostgrestException fetching pending petty cash requests:');
      debugPrint('Message: ${e.message}');
      debugPrint('Code: ${e.code}');
      debugPrint('Details: ${e.details}');
      debugPrint('Hint: ${e.hint}');
      rethrow;
    } catch (e) {
      debugPrint('Error fetching pending petty cash requests: $e');
      debugPrint('Error type: ${e.runtimeType}');
      debugPrint('Stack trace: ${StackTrace.current}');
      rethrow;
    }
  }

  /// Create a new petty cash request
  Future<PettyCashModel> createRequest(PettyCashModel request) async {
    try {
      debugPrint('Creating petty cash request: ${request.toJson()}');
      
      final response = await _supabase
          .from('petty_cash')
          .insert(request.toJson())
          .select()
          .single();

      debugPrint('Petty cash request created: $response');
      final createdRequest = PettyCashModel.fromJson(response);

      // Send email notification to manager
      try {
        final emailService = EmailService();
        await emailService.sendRequestNotificationToManager(
          employeeId: request.userId,
          requestType: 'petty_cash',
          requestDetails: {
            'amount': request.amount,
            'category': request.category,
            'description': request.description,
            'created_at': request.createdAt.toIso8601String(),
          },
        );
      } catch (e) {
        debugPrint('Error sending email notification: $e');
        // Don't fail the request creation if email fails
      }

      return createdRequest;
    } catch (e) {
      debugPrint('Error creating petty cash request: $e');
      rethrow;
    }
  }

  /// Approve a petty cash request
  Future<void> approveRequest(String requestId, String approvedBy) async {
    try {
      // Get request details before updating
      final requestResponse = await _supabase
          .from('petty_cash')
          .select()
          .eq('id', requestId)
          .single();
      
      final request = PettyCashModel.fromJson(requestResponse);

      // Update request status
      final updateResponse = await _supabase
          .from('petty_cash')
          .update({
            'status': 'approved',
            'approved_by': approvedBy,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId)
          .eq('status', 'pending')
          .select('id');

      if ((updateResponse as List).isEmpty) {
        throw Exception('Petty cash request is already processed or not accessible.');
      }

      // Send email notification to employee
      try {
        final emailService = EmailService();
        await emailService.sendDecisionNotificationToEmployee(
          employeeId: request.userId,
          requestType: 'petty_cash',
          decision: 'approved',
          requestDetails: {
            'amount': request.amount,
            'category': request.category,
            'description': request.description,
          },
        );
      } catch (e) {
        debugPrint('Error sending approval email: $e');
        // Don't fail the approval if email fails
      }
    } catch (e) {
      debugPrint('Error approving petty cash request: $e');
      rethrow;
    }
  }

  /// Reject a petty cash request
  Future<void> rejectRequest(String requestId, String rejectedBy, String reason) async {
    try {
      // Get request details before updating
      final requestResponse = await _supabase
          .from('petty_cash')
          .select()
          .eq('id', requestId)
          .single();
      
      final request = PettyCashModel.fromJson(requestResponse);

      // Update request status
      final updateResponse = await _supabase
          .from('petty_cash')
          .update({
            'status': 'rejected',
            'rejected_by': rejectedBy,
            'rejection_reason': reason,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId)
          .eq('status', 'pending')
          .select('id');

      if ((updateResponse as List).isEmpty) {
        throw Exception('Petty cash request is already processed or not accessible.');
      }

      // Send email notification to employee
      try {
        final emailService = EmailService();
        await emailService.sendDecisionNotificationToEmployee(
          employeeId: request.userId,
          requestType: 'petty_cash',
          decision: 'rejected',
          requestDetails: {
            'amount': request.amount,
            'category': request.category,
            'description': request.description,
          },
          reason: reason,
        );
      } catch (e) {
        debugPrint('Error sending rejection email: $e');
        // Don't fail the rejection if email fails
      }
    } catch (e) {
      debugPrint('Error rejecting petty cash request: $e');
      rethrow;
    }
  }
}
