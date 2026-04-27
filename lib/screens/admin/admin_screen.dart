import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../services/leave_service.dart';
import '../../services/petty_cash_service.dart';
import '../../services/travel_service.dart';
import 'leave_approval_screen.dart';
import 'team_management_screen.dart';
import 'employee_approval_screen.dart';
import 'petty_cash_approval_screen.dart';
import 'travel_approval_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final LeaveService _leaveService = LeaveService();
  final SupabaseClient _supabase = Supabase.instance.client;
  int _pendingLeaves = 0;
  int _pendingPettyCash = 0;
  int _pendingTravel = 0;
  int _pendingEmployeeApprovals = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPendingApprovals();
  }

  Future<void> _loadPendingApprovals() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      final userRole = authProvider.currentUser?.role;

      if (userId == null) return;

      // Load all pending counts in parallel
      final results = await Future.wait([
        _loadPendingLeaves(userId, userRole),
        _loadPendingPettyCash(userId, userRole),
        _loadPendingTravel(userId, userRole),
        _loadPendingEmployeeApprovals(userId, userRole),
      ]);

      setState(() {
        _pendingLeaves = results[0];
        _pendingPettyCash = results[1];
        _pendingTravel = results[2];
        _pendingEmployeeApprovals = results[3];
      });
    } catch (e) {
      debugPrint('Error loading pending approvals: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<int> _loadPendingLeaves(String userId, String? userRole) async {
    try {
      if (userRole == 'manager') {
        final teamLeaves = await _leaveService.getPendingTeamLeaves(userId);
        return teamLeaves.length;
      } else if (userRole == 'admin') {
        final allLeaves = await _leaveService.getPendingLeaves();
        return allLeaves.length;
      }
      return 0;
    } catch (e) {
      debugPrint('Error loading pending leaves count: $e');
      return 0;
    }
  }

  Future<int> _loadPendingPettyCash(String userId, String? userRole) async {
    try {
      if (userRole == 'manager' || userRole == 'admin') {
        final pettyCashService = PettyCashService();
        final requests = await pettyCashService.getPendingRequests();
        return requests.length;
      }
      return 0;
    } catch (e) {
      debugPrint('Error loading pending petty cash count: $e');
      return 0;
    }
  }

  Future<int> _loadPendingTravel(String userId, String? userRole) async {
    try {
      if (userRole == 'manager' || userRole == 'admin') {
        final travelService = TravelService();
        final requests = await travelService.getPendingRequests();
        return requests.length;
      }
      return 0;
    } catch (e) {
      debugPrint('Error loading pending travel count: $e');
      return 0;
    }
  }

  Future<int> _loadPendingEmployeeApprovals(String userId, String? userRole) async {
    try {
      if (userRole == 'admin') {
        final response = await _supabase
            .from('employees')
            .select('id')
            .eq('account_status', 'pending_approval');
        return response.length;
      }
      if (userRole == 'manager') {
        final response = await _supabase
            .from('employees')
            .select('id')
            .eq('account_status', 'pending_approval')
            .eq('manager_id', userId);
        return response.length;
      }
      return 0;
    } catch (e) {
      debugPrint('Error loading pending employee approvals count: $e');
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final userRole = authProvider.currentUser?.role ?? 'employee';

    // Only show admin screen to admins and managers
    if (userRole != 'admin' && userRole != 'manager') {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Admin'),
        ),
        body: Center(
          child: Text(
            'You do not have permission to access this section',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadPendingApprovals,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
              padding: EdgeInsets.all(4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Approval Workflows',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SizedBox(height: 2.h),
                  _buildApprovalCard(
                    context,
                    'Leave Requests',
                    _pendingLeaves,
                    Icons.calendar_today_outlined,
                    Colors.blue,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LeaveApprovalScreen(),
                        ),
                      ).then((_) => _loadPendingApprovals()); // Refresh counts after returning
                    },
                  ),
                  SizedBox(height: 2.h),
                  _buildApprovalCard(
                    context,
                    'Petty Cash Requests',
                    _pendingPettyCash,
                    Icons.account_balance_wallet_outlined,
                    Colors.green,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PettyCashApprovalScreen(),
                        ),
                      ).then((_) => _loadPendingApprovals()); // Refresh counts after returning
                    },
                  ),
                  SizedBox(height: 2.h),
                  _buildApprovalCard(
                    context,
                    'Travel Requests',
                    _pendingTravel,
                    Icons.flight_outlined,
                    Colors.orange,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TravelApprovalScreen(),
                        ),
                      ).then((_) => _loadPendingApprovals()); // Refresh counts after returning
                    },
                  ),
                  SizedBox(height: 2.h),
                  _buildApprovalCard(
                    context,
                    'Permission Requests',
                    0,
                    Icons.lock_outlined,
                    Colors.purple,
                    () {
                      // Navigate to permission approvals
                    },
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'Management',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SizedBox(height: 2.h),
                  _buildManagementCard(
                    context,
                    'Team Management',
                    Icons.people_outlined,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TeamManagementScreen(),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 2.h),
                  _buildManagementCard(
                    context,
                    'Employee Approvals',
                    Icons.person_add_outlined,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EmployeeApprovalScreen(),
                        ),
                      ).then((_) => _loadPendingApprovals());
                    },
                    badgeCount: _pendingEmployeeApprovals,
                  ),
                  SizedBox(height: 2.h),
                  _buildManagementCard(
                    context,
                    'Asset Management',
                    Icons.inventory_outlined,
                    () {
                      // Navigate to asset management
                    },
                  ),
                  SizedBox(height: 2.h),
                  _buildManagementCard(
                    context,
                    'Reports & Analytics',
                    Icons.analytics_outlined,
                    () {
                      // Navigate to reports
                    },
                  ),
                ],
              ),
            ),
      ),
    );
  }

  Widget _buildApprovalCard(
    BuildContext context,
    String title,
    int count,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(4.w),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(3.w),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 24.sp),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SizedBox(height: 0.5.h),
                    Text(
                      '$count pending',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ],
                ),
              ),
              if (count > 0)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    count.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              SizedBox(width: 2.w),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManagementCard(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap,
    {int badgeCount = 0}
  ) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badgeCount > 0)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            SizedBox(width: 2.w),
            Icon(Icons.chevron_right, color: Colors.grey[400]),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
