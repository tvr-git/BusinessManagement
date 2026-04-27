import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../models/leave_model.dart';

class LeaveRequestItem extends StatelessWidget {
  final LeaveModel leave;
  final VoidCallback? onTap;

  const LeaveRequestItem({
    super.key,
    required this.leave,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: 1.h),
      child: ListTile(
        leading: Container(
          padding: EdgeInsets.all(2.w),
          decoration: BoxDecoration(
            color: _getStatusColor(leave.status).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            _getStatusIcon(leave.status),
            color: _getStatusColor(leave.status),
            size: 20.sp,
          ),
        ),
        title: Text(
          _getLeaveTypeLabel(leave.type),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 0.5.h),
            Text(
              '${DateFormat('MMM dd').format(leave.startDate)} - ${DateFormat('MMM dd, yyyy').format(leave.endDate)}',
            ),
            if (leave.isHalfDay) Text('Half Day'),
            SizedBox(height: 0.5.h),
            Text(
              _getStatusLabel(leave.status),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _getStatusColor(leave.status),
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
        onTap: onTap,
      ),
    );
  }

  String _getLeaveTypeLabel(LeaveType type) {
    switch (type) {
      case LeaveType.casual:
        return 'Casual Leave';
      case LeaveType.sick:
        return 'Sick Leave';
      case LeaveType.emergency:
        return 'Emergency Leave';
      case LeaveType.leaveWithoutPay:
        return 'Leave Without Pay';
    }
  }

  String _getStatusLabel(LeaveStatus status) {
    switch (status) {
      case LeaveStatus.pending:
        return 'Pending';
      case LeaveStatus.approved:
        return 'Approved';
      case LeaveStatus.rejected:
        return 'Rejected';
      case LeaveStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color _getStatusColor(LeaveStatus status) {
    switch (status) {
      case LeaveStatus.pending:
        return Colors.orange;
      case LeaveStatus.approved:
        return Colors.green;
      case LeaveStatus.rejected:
        return Colors.red;
      case LeaveStatus.cancelled:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(LeaveStatus status) {
    switch (status) {
      case LeaveStatus.pending:
        return Icons.pending_outlined;
      case LeaveStatus.approved:
        return Icons.check_circle_outline;
      case LeaveStatus.rejected:
        return Icons.cancel_outlined;
      case LeaveStatus.cancelled:
        return Icons.block_outlined;
    }
  }
}
