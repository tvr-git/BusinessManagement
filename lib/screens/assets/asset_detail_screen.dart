import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../models/asset_model.dart';

class AssetDetailScreen extends StatelessWidget {
  final AssetModel asset;

  const AssetDetailScreen({super.key, required this.asset});

  Color _getStatusColor(AssetStatus status) {
    switch (status) {
      case AssetStatus.available:
        return Colors.green;
      case AssetStatus.assigned:
        return Colors.blue;
      case AssetStatus.maintenance:
        return Colors.orange;
      case AssetStatus.retired:
        return Colors.grey;
    }
  }

  String _getStatusLabel(AssetStatus status) {
    switch (status) {
      case AssetStatus.available:
        return 'Available';
      case AssetStatus.assigned:
        return 'Assigned';
      case AssetStatus.maintenance:
        return 'Maintenance';
      case AssetStatus.retired:
        return 'Retired';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asset Details'),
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
                color: _getStatusColor(asset.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _getStatusLabel(asset.status),
                style: TextStyle(
                  color: _getStatusColor(asset.status),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(height: 3.h),
            // Name
            _buildDetailRow(
              context,
              Icons.inventory_2_outlined,
              'Asset Name',
              asset.name,
              Colors.blue,
            ),
            SizedBox(height: 2.h),
            // Category
            _buildDetailRow(
              context,
              Icons.category_outlined,
              'Category',
              asset.category,
              Colors.grey,
            ),
            if (asset.serialNumber != null) ...[
              SizedBox(height: 2.h),
              _buildDetailRow(
                context,
                Icons.qr_code_outlined,
                'Serial Number',
                asset.serialNumber!,
                Colors.grey,
              ),
            ],
            SizedBox(height: 2.h),
            // Created Date
            _buildDetailRow(
              context,
              Icons.calendar_today_outlined,
              'Added On',
              DateFormat('MMM dd, yyyy').format(asset.createdAt),
              Colors.grey,
            ),
          ],
        ),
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
