import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../models/petty_cash_model.dart';
import '../../services/petty_cash_service.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';

class PettyCashApprovalScreen extends StatefulWidget {
  const PettyCashApprovalScreen({super.key});

  @override
  State<PettyCashApprovalScreen> createState() => _PettyCashApprovalScreenState();
}

class _PettyCashApprovalScreenState extends State<PettyCashApprovalScreen> with WidgetsBindingObserver {
  final PettyCashService _service = PettyCashService();
  List<PettyCashModel> _requests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadRequests();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh when app comes to foreground
      _loadRequests();
    }
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;
      
      debugPrint('Loading petty cash requests for: ${currentUser?.email}');
      debugPrint('User role: ${currentUser?.role}');
      debugPrint('User ID: ${currentUser?.id}');
      
      try {
        final requests = await _service.getPendingRequests();
        
        debugPrint('Loaded ${requests.length} requests');
        setState(() => _requests = requests);
        
        if (requests.isEmpty && mounted) {
          debugPrint('No requests found.');
          debugPrint('This could mean:');
          debugPrint('1. No pending requests exist');
          debugPrint('2. Employee requests don\'t have this manager as their manager_id');
          debugPrint('3. RLS policy is blocking access');
          
          // Try to verify by checking if we can query at all
          try {
            final testQuery = await _service.getPendingRequests();
            debugPrint('Test query returned ${testQuery.length} results');
          } catch (e) {
            debugPrint('Test query error: $e');
          }
        }
      } catch (e) {
        debugPrint('Exception in _loadRequests: $e');
        debugPrint('Stack trace: ${StackTrace.current}');
        rethrow;
      }
    } catch (e) {
      debugPrint('Error loading requests: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading requests: ${e.toString()}'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _approveRequest(PettyCashModel request) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?.id;
    
    if (userId == null) return;

    try {
      await _service.approveRequest(request.id, userId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Request approved'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadRequests();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _rejectRequest(PettyCashModel request) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Request'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(
            labelText: 'Rejection Reason',
            hintText: 'Enter reason for rejection',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true || reasonController.text.trim().isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?.id;
    
    if (userId == null) return;

    try {
      await _service.rejectRequest(request.id, userId, reasonController.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Request rejected'),
            backgroundColor: Colors.orange,
          ),
        );
        await _loadRequests();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Petty Cash Approvals'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadRequests,
              child: _requests.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(8.h),
                        child: Column(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: 64.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              'No pending requests',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.all(4.w),
                      itemCount: _requests.length,
                      itemBuilder: (context, index) {
                        final request = _requests[index];
                        return Card(
                          margin: EdgeInsets.only(bottom: 2.h),
                          child: Padding(
                            padding: EdgeInsets.all(4.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '\$${request.amount.toStringAsFixed(2)}',
                                            style: Theme.of(context).textTheme.headlineSmall,
                                          ),
                                          SizedBox(height: 0.5.h),
                                          Text(
                                            request.category,
                                            style: Theme.of(context).textTheme.bodyMedium,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 3.w,
                                        vertical: 1.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'Pending',
                                        style: TextStyle(
                                          color: Colors.orange,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (request.description != null) ...[
                                  SizedBox(height: 2.h),
                                  Text(
                                    request.description!,
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                                SizedBox(height: 2.h),
                                FutureBuilder<UserModel?>(
                                  future: UserService().getEmployeeById(request.userId),
                                  builder: (context, snapshot) {
                                    return Text(
                                      'Requested by: ${snapshot.data?.fullName ?? snapshot.data?.email ?? "Loading..."}',
                                      style: TextStyle(
                                        fontSize: 11.sp,
                                        color: Colors.grey[600],
                                      ),
                                    );
                                  },
                                ),
                                SizedBox(height: 1.h),
                                Text(
                                  DateFormat('MMM dd, yyyy').format(request.createdAt),
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    color: Colors.grey[500],
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _rejectRequest(request),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.red,
                                        ),
                                        child: const Text('Reject'),
                                      ),
                                    ),
                                    SizedBox(width: 2.w),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => _approveRequest(request),
                                        child: const Text('Approve'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
