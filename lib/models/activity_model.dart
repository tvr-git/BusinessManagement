import 'package:flutter/material.dart';

enum ActivityType {
  leaveApproved,
  leaveRejected,
  leaveRequested,
  taskAssigned,
  taskCompleted,
  messageReceived,
  announcementCreated,
  pettyCashRequested,
  pettyCashApproved,
  pettyCashRejected,
  travelRequested,
  travelApproved,
  travelRejected,
}

class ActivityModel {
  final String id;
  final ActivityType type;
  final String title;
  final String subtitle;
  final DateTime createdAt;
  final String? relatedId; // ID of related leave/task/message

  ActivityModel({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.createdAt,
    this.relatedId,
  });

  IconData get icon {
    switch (type) {
      case ActivityType.leaveApproved:
        return Icons.check_circle_outline;
      case ActivityType.leaveRejected:
        return Icons.cancel_outlined;
      case ActivityType.leaveRequested:
        return Icons.calendar_today_outlined;
      case ActivityType.taskAssigned:
        return Icons.task_outlined;
      case ActivityType.taskCompleted:
        return Icons.check_circle;
      case ActivityType.messageReceived:
        return Icons.message_outlined;
      case ActivityType.announcementCreated:
        return Icons.announcement_outlined;
      case ActivityType.pettyCashRequested:
        return Icons.account_balance_wallet_outlined;
      case ActivityType.pettyCashApproved:
        return Icons.check_circle_outline;
      case ActivityType.pettyCashRejected:
        return Icons.cancel_outlined;
      case ActivityType.travelRequested:
        return Icons.flight_outlined;
      case ActivityType.travelApproved:
        return Icons.check_circle_outline;
      case ActivityType.travelRejected:
        return Icons.cancel_outlined;
    }
  }

  Color get color {
    switch (type) {
      case ActivityType.leaveApproved:
      case ActivityType.taskCompleted:
      case ActivityType.pettyCashApproved:
      case ActivityType.travelApproved:
        return Colors.green;
      case ActivityType.leaveRejected:
      case ActivityType.pettyCashRejected:
      case ActivityType.travelRejected:
        return Colors.red;
      case ActivityType.leaveRequested:
        return Colors.blue;
      case ActivityType.taskAssigned:
        return Colors.orange;
      case ActivityType.messageReceived:
        return Colors.purple;
      case ActivityType.announcementCreated:
        return Colors.teal;
      case ActivityType.pettyCashRequested:
        return Colors.purple;
      case ActivityType.travelRequested:
        return Colors.teal;
    }
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else {
      return 'Just now';
    }
  }
}
