import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import '../providers/auth_provider.dart';

/// Service for handling real-time notifications
class NotificationService {
  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _pettyCashChannel;
  RealtimeChannel? _travelChannel;
  RealtimeChannel? _leaveChannel;

  /// Initialize real-time subscriptions for pending requests
  /// Call this when a manager/admin logs in
  void initializeNotifications(String userId, String userRole) {
    if (userRole != 'manager' && userRole != 'admin') {
      return; // Only managers and admins need notifications
    }

    debugPrint('Initializing real-time notifications for $userRole: $userId');

    // Subscribe to petty cash requests
    _pettyCashChannel = _supabase
        .channel('petty_cash_requests')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'petty_cash',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'status',
            value: 'pending',
          ),
          callback: (payload) {
            debugPrint('New petty cash request: ${payload.newRecord}');
            // You can show a notification here or update UI
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'petty_cash',
          callback: (payload) {
            debugPrint('Petty cash request updated: ${payload.newRecord}');
          },
        )
        .subscribe();

    // Subscribe to travel requests
    _travelChannel = _supabase
        .channel('travel_requests')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'travel_requests',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'status',
            value: 'pending',
          ),
          callback: (payload) {
            debugPrint('New travel request: ${payload.newRecord}');
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'travel_requests',
          callback: (payload) {
            debugPrint('Travel request updated: ${payload.newRecord}');
          },
        )
        .subscribe();

    // Subscribe to leave requests
    _leaveChannel = _supabase
        .channel('leave_requests')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'leaves',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'status',
            value: 'pending',
          ),
          callback: (payload) {
            debugPrint('New leave request: ${payload.newRecord}');
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'leaves',
          callback: (payload) {
            debugPrint('Leave request updated: ${payload.newRecord}');
          },
        )
        .subscribe();
  }

  /// Clean up subscriptions when user logs out
  void dispose() {
    debugPrint('Disposing notification subscriptions');
    _pettyCashChannel?.unsubscribe();
    _travelChannel?.unsubscribe();
    _leaveChannel?.unsubscribe();
  }

  /// Show a notification snackbar (can be enhanced with local notifications)
  static void showNotification(BuildContext context, String message, {Color? backgroundColor}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor ?? Colors.blue,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'View',
          textColor: Colors.white,
          onPressed: () {
            // Navigate to relevant screen
          },
        ),
      ),
    );
  }
}
