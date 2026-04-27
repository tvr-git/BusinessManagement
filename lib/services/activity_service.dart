import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/activity_model.dart';
import '../models/leave_model.dart';
import '../models/task_model.dart';

class ActivityService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<ActivityModel>> getRecentActivities(String userId, {int limit = 10}) async {
    final activities = <ActivityModel>[];

    try {
      // Get recent leave activities
      final leaves = await _supabase
          .from('leaves')
          .select()
          .eq('user_id', userId)
          .order('updated_at', ascending: false)
          .limit(limit);

      for (var leave in leaves as List) {
        final status = LeaveStatus.values.firstWhere(
          (e) => e.name == leave['status'],
          orElse: () => LeaveStatus.pending,
        );

        if (status == LeaveStatus.approved) {
          activities.add(ActivityModel(
            id: 'leave_${leave['id']}',
            type: ActivityType.leaveApproved,
            title: 'Leave Request Approved',
            subtitle: 'Your ${leave['type']} leave request has been approved',
            createdAt: DateTime.parse(leave['approved_at'] ?? leave['updated_at']),
            relatedId: leave['id'],
          ));
        } else if (status == LeaveStatus.rejected) {
          activities.add(ActivityModel(
            id: 'leave_${leave['id']}',
            type: ActivityType.leaveRejected,
            title: 'Leave Request Rejected',
            subtitle: leave['rejection_reason'] ?? 'Your leave request has been rejected',
            createdAt: DateTime.parse(leave['rejected_at'] ?? leave['updated_at']),
            relatedId: leave['id'],
          ));
        } else if (status == LeaveStatus.pending) {
          activities.add(ActivityModel(
            id: 'leave_${leave['id']}',
            type: ActivityType.leaveRequested,
            title: 'Leave Request Submitted',
            subtitle: 'Your ${leave['type']} leave request is pending approval',
            createdAt: DateTime.parse(leave['created_at']),
            relatedId: leave['id'],
          ));
        }
      }

      // Get recent task activities
      final tasks = await _supabase
          .from('tasks')
          .select()
          .eq('assigned_to', userId)
          .order('updated_at', ascending: false)
          .limit(limit);

      for (var task in tasks as List) {
        final status = TaskStatus.values.firstWhere(
          (e) => e.name == task['status'],
          orElse: () => TaskStatus.pending,
        );

        if (status == TaskStatus.completed) {
          activities.add(ActivityModel(
            id: 'task_${task['id']}',
            type: ActivityType.taskCompleted,
            title: 'Task Completed',
            subtitle: 'Task "${task['title']}" has been completed',
            createdAt: DateTime.parse(task['completed_at'] ?? task['updated_at']),
            relatedId: task['id'],
          ));
        } else {
          activities.add(ActivityModel(
            id: 'task_${task['id']}',
            type: ActivityType.taskAssigned,
            title: 'Task Assigned',
            subtitle: 'New task "${task['title']}" assigned to you',
            createdAt: DateTime.parse(task['created_at']),
            relatedId: task['id'],
          ));
        }
      }

      // Get recent messages
      final messages = await _supabase
          .from('messages')
          .select()
          .eq('receiver_id', userId)
          .eq('is_read', false)
          .order('created_at', ascending: false)
          .limit(limit);

      for (var message in messages as List) {
        activities.add(ActivityModel(
          id: 'message_${message['id']}',
          type: ActivityType.messageReceived,
          title: 'New Message',
          subtitle: message['content'] ?? 'You have a new message',
          createdAt: DateTime.parse(message['created_at']),
          relatedId: message['id'],
        ));
      }

      // Get recent petty cash activities
      final pettyCashRequests = await _supabase
          .from('petty_cash')
          .select()
          .eq('user_id', userId)
          .order('updated_at', ascending: false)
          .limit(limit);

      for (var request in pettyCashRequests as List) {
        final status = request['status'] as String?;
        if (status == 'approved') {
          activities.add(ActivityModel(
            id: 'petty_cash_${request['id']}',
            type: ActivityType.pettyCashApproved,
            title: 'Petty Cash Request Approved',
            subtitle: 'Your request for \$${request['amount']} has been approved',
            createdAt: DateTime.parse(request['updated_at'] ?? request['created_at']),
            relatedId: request['id'],
          ));
        } else if (status == 'rejected') {
          activities.add(ActivityModel(
            id: 'petty_cash_${request['id']}',
            type: ActivityType.pettyCashRejected,
            title: 'Petty Cash Request Rejected',
            subtitle: request['rejection_reason'] ?? 'Your petty cash request has been rejected',
            createdAt: DateTime.parse(request['updated_at'] ?? request['created_at']),
            relatedId: request['id'],
          ));
        } else if (status == 'pending') {
          activities.add(ActivityModel(
            id: 'petty_cash_${request['id']}',
            type: ActivityType.pettyCashRequested,
            title: 'Petty Cash Request Submitted',
            subtitle: 'Your request for \$${request['amount']} (${request['category']}) is pending approval',
            createdAt: DateTime.parse(request['created_at']),
            relatedId: request['id'],
          ));
        }
      }

      // Get recent travel activities
      final travelRequests = await _supabase
          .from('travel_requests')
          .select()
          .eq('user_id', userId)
          .order('updated_at', ascending: false)
          .limit(limit);

      for (var request in travelRequests as List) {
        final status = request['status'] as String?;
        if (status == 'approved') {
          activities.add(ActivityModel(
            id: 'travel_${request['id']}',
            type: ActivityType.travelApproved,
            title: 'Travel Request Approved',
            subtitle: 'Your travel request to ${request['destination']} has been approved',
            createdAt: DateTime.parse(request['updated_at'] ?? request['created_at']),
            relatedId: request['id'],
          ));
        } else if (status == 'rejected') {
          activities.add(ActivityModel(
            id: 'travel_${request['id']}',
            type: ActivityType.travelRejected,
            title: 'Travel Request Rejected',
            subtitle: request['rejection_reason'] ?? 'Your travel request has been rejected',
            createdAt: DateTime.parse(request['updated_at'] ?? request['created_at']),
            relatedId: request['id'],
          ));
        } else if (status == 'pending') {
          activities.add(ActivityModel(
            id: 'travel_${request['id']}',
            type: ActivityType.travelRequested,
            title: 'Travel Request Submitted',
            subtitle: 'Your travel request to ${request['destination']} is pending approval',
            createdAt: DateTime.parse(request['created_at']),
            relatedId: request['id'],
          ));
        }
      }

      // Sort by date and limit
      activities.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return activities.take(limit).toList();
    } catch (e) {
      debugPrint('Error loading activities: $e');
      return [];
    }
  }
}
