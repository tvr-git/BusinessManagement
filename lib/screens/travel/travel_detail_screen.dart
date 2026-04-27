import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../models/travel_model.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';

class TravelDetailScreen extends StatelessWidget {
  final TravelModel request;

  const TravelDetailScreen({super.key, required this.request});

  Color _getStatusColor(TravelStatus status) {
    switch (status) {
      case TravelStatus.pending:
        return Colors.orange;
      case TravelStatus.approved:
        return Colors.green;
      case TravelStatus.rejected:
        return Colors.red;
    }
  }

  String _getStatusLabel(TravelStatus status) {
    switch (status) {
      case TravelStatus.pending:
        return 'Pending';
      case TravelStatus.approved:
        return 'Approved';
      case TravelStatus.rejected:
        return 'Rejected';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Travel Request Details'),
      ),
      body: FutureBuilder<UserModel?>(
        future: UserService().getEmployeeById(request.userId),
        builder: (context, snapshot) {
          final user = snapshot.data;
          return SingleChildScrollView(
            padding: EdgeInsets.all(4.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status Badge
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                  decoration: BoxDecoration(
                    color: _getStatusColor(request.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getStatusLabel(request.status),
                    style: TextStyle(
                      color: _getStatusColor(request.status),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(height: 3.h),
                // Destination
                _buildDetailRow(
                  context,
                  Icons.location_on_outlined,
                  'Destination',
                  request.destination,
                  Colors.blue,
                ),
                SizedBox(height: 2.h),
                // Purpose
                _buildDetailRow(
                  context,
                  Icons.description,
                  'Purpose',
                  request.purpose,
                  Colors.grey,
                ),
                SizedBox(height: 2.h),
                // Dates
                _buildDetailRow(
                  context,
                  Icons.calendar_today_outlined,
                  'Travel Dates',
                  '${DateFormat('MMM dd, yyyy').format(request.startDate)} - ${DateFormat('MMM dd, yyyy').format(request.endDate)}',
                  Colors.grey,
                ),
                SizedBox(height: 2.h),
                // Duration
                _buildDetailRow(
                  context,
                  Icons.access_time_outlined,
                  'Duration',
                  '${request.endDate.difference(request.startDate).inDays + 1} days',
                  Colors.grey,
                ),
                if (request.estimatedCost != null) ...[
                  SizedBox(height: 2.h),
                  _buildDetailRow(
                    context,
                    Icons.attach_money,
                    'Estimated Cost',
                    '\$${request.estimatedCost!.toStringAsFixed(2)}',
                    Colors.green,
                  ),
                ],
                SizedBox(height: 2.h),
                // Requested By
                _buildDetailRow(
                  context,
                  Icons.person_outlined,
                  'Requested By',
                  user?.fullName ?? user?.email ?? 'Loading...',
                  Colors.grey,
                ),
                SizedBox(height: 2.h),
                // Created Date
                _buildDetailRow(
                  context,
                  Icons.calendar_today_outlined,
                  'Requested On',
                  DateFormat('MMM dd, yyyy').format(request.createdAt),
                  Colors.grey,
                ),
                if (request.status == TravelStatus.approved) ...[
                  SizedBox(height: 2.h),
                  _buildDetailRow(
                    context,
                    Icons.check_circle_outlined,
                    'Approved On',
                    DateFormat('MMM dd, yyyy').format(request.updatedAt),
                    Colors.green,
                  ),
                ],
                if (request.status == TravelStatus.rejected) ...[
                  SizedBox(height: 2.h),
                  _buildDetailRow(
                    context,
                    Icons.cancel_outlined,
                    'Rejected On',
                    DateFormat('MMM dd, yyyy').format(request.updatedAt),
                    Colors.red,
                  ),
                  if (request.rejectionReason != null) ...[
                    SizedBox(height: 2.h),
                    _buildDetailRow(
                      context,
                      Icons.info_outlined,
                      'Rejection Reason',
                      request.rejectionReason!,
                      Colors.red,
                    ),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20.sp),
        SizedBox(width: 2.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
