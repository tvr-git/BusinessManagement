import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import '../models/leave_model.dart';

class LeaveBalanceCard extends StatelessWidget {
  final LeaveBalance balance;

  const LeaveBalanceCard({super.key, required this.balance});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(4.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Leave Balance',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: 3.h),
            _buildBalanceItem(
              context,
              'Casual Leave',
              balance.casualLeaveRemaining,
              balance.casualLeave,
              Colors.blue,
            ),
            SizedBox(height: 2.h),
            _buildBalanceItem(
              context,
              'Sick Leave',
              balance.sickLeaveRemaining,
              balance.sickLeave,
              Colors.orange,
            ),
            SizedBox(height: 2.h),
            _buildBalanceItem(
              context,
              'Emergency Leave',
              balance.emergencyLeaveRemaining,
              balance.emergencyLeave,
              Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceItem(
    BuildContext context,
    String label,
    int remaining,
    int total,
    Color color,
  ) {
    final percentage = total > 0 ? remaining / total : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '$remaining / $total',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        SizedBox(height: 1.h),
        LinearProgressIndicator(
          value: percentage,
          backgroundColor: color.withOpacity(0.1),
          valueColor: AlwaysStoppedAnimation<Color>(color),
          minHeight: 8,
        ),
      ],
    );
  }
}
