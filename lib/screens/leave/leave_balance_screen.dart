import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/leave_service.dart';
import '../../models/leave_model.dart';
import '../../widgets/leave_balance_card.dart';
import '../../widgets/leave_request_item.dart';

class LeaveBalanceScreen extends StatefulWidget {
  const LeaveBalanceScreen({super.key});

  @override
  State<LeaveBalanceScreen> createState() => _LeaveBalanceScreenState();
}

class _LeaveBalanceScreenState extends State<LeaveBalanceScreen> {
  final LeaveService _leaveService = LeaveService();
  dynamic _balance;
  List<LeaveModel> _leaveHistory = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      if (userId != null) {
        final balance = await _leaveService.getLeaveBalance(userId);
        final leaves = await _leaveService.getUserLeaves(userId);
        setState(() {
          _balance = balance; // Can be null if no balance record exists
          _leaveHistory = leaves;
        });
      }
    } catch (e) {
      debugPrint('Error loading leave balance: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave Balance'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(4.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_balance != null) ...[
                      LeaveBalanceCard(balance: _balance),
                      SizedBox(height: 4.h),
                    ] else ...[
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(4.w),
                          child: Column(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 48.sp,
                                color: Colors.blue,
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                'Leave Balance Not Set',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              SizedBox(height: 1.h),
                              Text(
                                'Your leave balance will be set up by your administrator.',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 4.h),
                    ],
                    Text(
                      'Leave History',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    SizedBox(height: 2.h),
                    if (_leaveHistory.isEmpty)
                      Padding(
                        padding: EdgeInsets.all(8.h),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.history_outlined,
                                size: 64.sp,
                                color: Colors.grey[400],
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                'No leave history',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _leaveHistory.length,
                        itemBuilder: (context, index) {
                          return LeaveRequestItem(
                            leave: _leaveHistory[index],
                            onTap: () {
                              // Could show details dialog
                            },
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
