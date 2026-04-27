import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../models/petty_cash_model.dart';
import '../../services/petty_cash_service.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';

class PettyCashDetailScreen extends StatefulWidget {
  final PettyCashModel request;

  const PettyCashDetailScreen({super.key, required this.request});

  @override
  State<PettyCashDetailScreen> createState() => _PettyCashDetailScreenState();
}

class _PettyCashDetailScreenState extends State<PettyCashDetailScreen> {
  final PettyCashService _service = PettyCashService();
  final UserService _userService = UserService();
  bool _isLoading = false;
  UserModel? _user;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      final user = await _userService.getEmployeeById(widget.request.userId);
      setState(() => _user = user);
    } catch (e) {
      debugPrint('Error loading user: $e');
    }
  }

  Color _getStatusColor(PettyCashStatus status) {
    switch (status) {
      case PettyCashStatus.pending:
        return Colors.orange;
      case PettyCashStatus.approved:
        return Colors.green;
      case PettyCashStatus.rejected:
        return Colors.red;
    }
  }

  String _getStatusLabel(PettyCashStatus status) {
    switch (status) {
      case PettyCashStatus.pending:
        return 'Pending';
      case PettyCashStatus.approved:
        return 'Approved';
      case PettyCashStatus.rejected:
        return 'Rejected';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Petty Cash Request Details'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(4.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Badge
            Container(
              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
              decoration: BoxDecoration(
                color: _getStatusColor(widget.request.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _getStatusLabel(widget.request.status),
                style: TextStyle(
                  color: _getStatusColor(widget.request.status),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(height: 3.h),
            // Amount
            _buildDetailRow(
              Icons.attach_money,
              'Amount',
              '\$${widget.request.amount.toStringAsFixed(2)}',
              Colors.green,
            ),
            SizedBox(height: 2.h),
            // Category
            _buildDetailRow(
              Icons.category,
              'Category',
              widget.request.category,
              Colors.blue,
            ),
            SizedBox(height: 2.h),
            // Description
            if (widget.request.description != null) ...[
              _buildDetailRow(
                Icons.description,
                'Description',
                widget.request.description!,
                Colors.grey,
              ),
              SizedBox(height: 2.h),
            ],
            // Created Date
            _buildDetailRow(
              Icons.calendar_today_outlined,
              'Requested On',
              DateFormat('MMM dd, yyyy').format(widget.request.createdAt),
              Colors.grey,
            ),
            SizedBox(height: 2.h),
            // Requested By
            _buildDetailRow(
              Icons.person_outlined,
              'Requested By',
              _user?.fullName ?? _user?.email ?? 'Loading...',
              Colors.grey,
            ),
            if (widget.request.status == PettyCashStatus.approved) ...[
              SizedBox(height: 2.h),
              _buildDetailRow(
                Icons.check_circle_outlined,
                'Approved On',
                DateFormat('MMM dd, yyyy').format(widget.request.updatedAt),
                Colors.green,
              ),
            ],
            if (widget.request.status == PettyCashStatus.rejected) ...[
              SizedBox(height: 2.h),
              _buildDetailRow(
                Icons.cancel_outlined,
                'Rejected On',
                DateFormat('MMM dd, yyyy').format(widget.request.updatedAt),
                Colors.red,
              ),
              if (widget.request.rejectionReason != null) ...[
                SizedBox(height: 2.h),
                _buildDetailRow(
                  Icons.info_outlined,
                  'Rejection Reason',
                  widget.request.rejectionReason!,
                  Colors.red,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, Color color) {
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
