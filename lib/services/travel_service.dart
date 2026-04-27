import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/travel_model.dart';
import 'email_service.dart';

class TravelService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get all travel requests for the current user
  Future<List<TravelModel>> getUserRequests(String userId) async {
    try {
      final response = await _supabase
          .from('travel_requests')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => TravelModel.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('Error fetching user travel requests: $e');
      rethrow;
    }
  }

  /// Get pending requests for managers/admins (team requests)
  /// RLS policies automatically filter to show only team member requests
  Future<List<TravelModel>> getPendingRequests() async {
    try {
      debugPrint('Fetching pending travel requests...');
      final response = await _supabase
          .from('travel_requests')
          .select()
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      final requests = (response as List)
          .map((json) => TravelModel.fromJson(json))
          .toList();
      
      debugPrint('Found ${requests.length} pending travel requests');
      return requests;
    } catch (e) {
      debugPrint('Error fetching pending travel requests: $e');
      debugPrint('Error type: ${e.runtimeType}');
      rethrow;
    }
  }

  /// Create a new travel request
  Future<TravelModel> createRequest(TravelModel request) async {
    try {
      debugPrint('Creating travel request: ${request.toJson()}');
      
      final response = await _supabase
          .from('travel_requests')
          .insert(request.toJson())
          .select()
          .single();

      debugPrint('Travel request created: $response');
      final createdRequest = TravelModel.fromJson(response);

      // Send email notification to manager
      try {
        final emailService = EmailService();
        await emailService.sendRequestNotificationToManager(
          employeeId: request.userId,
          requestType: 'travel',
          requestDetails: {
            'destination': request.destination,
            'purpose': request.purpose,
            'start_date': request.startDate.toIso8601String(),
            'end_date': request.endDate.toIso8601String(),
            'estimated_cost': request.estimatedCost,
          },
        );
      } catch (e) {
        debugPrint('Error sending email notification: $e');
        // Don't fail the request creation if email fails
      }

      return createdRequest;
    } catch (e) {
      debugPrint('Error creating travel request: $e');
      rethrow;
    }
  }

  /// Approve a travel request
  Future<void> approveRequest(String requestId, String approvedBy) async {
    try {
      // Get request details before updating
      final requestResponse = await _supabase
          .from('travel_requests')
          .select()
          .eq('id', requestId)
          .single();
      
      final request = TravelModel.fromJson(requestResponse);

      // Update request status
      final updateResponse = await _supabase
          .from('travel_requests')
          .update({
            'status': 'approved',
            'approved_by': approvedBy,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId)
          .eq('status', 'pending')
          .select('id');

      if ((updateResponse as List).isEmpty) {
        throw Exception('Travel request is already processed or not accessible.');
      }

      // Send email notification to employee
      try {
        final emailService = EmailService();
        await emailService.sendDecisionNotificationToEmployee(
          employeeId: request.userId,
          requestType: 'travel',
          decision: 'approved',
          requestDetails: {
            'destination': request.destination,
            'purpose': request.purpose,
            'start_date': request.startDate.toIso8601String(),
            'end_date': request.endDate.toIso8601String(),
            'estimated_cost': request.estimatedCost,
          },
        );
      } catch (e) {
        debugPrint('Error sending approval email: $e');
        // Don't fail the approval if email fails
      }
    } catch (e) {
      debugPrint('Error approving travel request: $e');
      rethrow;
    }
  }

  /// Reject a travel request
  Future<void> rejectRequest(String requestId, String rejectedBy, String reason) async {
    try {
      // Get request details before updating
      final requestResponse = await _supabase
          .from('travel_requests')
          .select()
          .eq('id', requestId)
          .single();
      
      final request = TravelModel.fromJson(requestResponse);

      // Update request status
      final updateResponse = await _supabase
          .from('travel_requests')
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
        throw Exception('Travel request is already processed or not accessible.');
      }

      // Send email notification to employee
      try {
        final emailService = EmailService();
        await emailService.sendDecisionNotificationToEmployee(
          employeeId: request.userId,
          requestType: 'travel',
          decision: 'rejected',
          requestDetails: {
            'destination': request.destination,
            'purpose': request.purpose,
            'start_date': request.startDate.toIso8601String(),
            'end_date': request.endDate.toIso8601String(),
            'estimated_cost': request.estimatedCost,
          },
          reason: reason,
        );
      } catch (e) {
        debugPrint('Error sending rejection email: $e');
        // Don't fail the rejection if email fails
      }
    } catch (e) {
      debugPrint('Error rejecting travel request: $e');
      rethrow;
    }
  }
}
