import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../services/approval_service.dart';
import '../../models/user_model.dart';

class EmployeeApprovalScreen extends StatefulWidget {
  const EmployeeApprovalScreen({super.key});

  @override
  State<EmployeeApprovalScreen> createState() => _EmployeeApprovalScreenState();
}

class _EmployeeApprovalScreenState extends State<EmployeeApprovalScreen> {
  final ApprovalService _approvalService = ApprovalService();
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _pendingApprovals = [];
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
      final managerId = authProvider.currentUser?.id;
      final userRole = authProvider.currentUser?.role;
      
      debugPrint('Loading pending approvals for: $managerId, role: $userRole');
      
      if (managerId != null) {
        List<Map<String, dynamic>> approvals = [];
        
        // Query employees table directly for pending_approval status
        // This is the source of truth since account_status is in employees table
        try {
          List<Map<String, dynamic>> pendingEmployees;
          
          if (userRole == 'admin') {
            // Admins see all pending employees
            final response = await _supabase
                .from('employees')
                .select()
                .eq('account_status', 'pending_approval')
                .order('created_at', ascending: false);
            pendingEmployees = List<Map<String, dynamic>>.from(response);
          } else {
            // Managers see only employees assigned to them (or unassigned employees)
            final response = await _supabase
                .from('employees')
                .select()
                .eq('account_status', 'pending_approval')
                .or('manager_id.eq.$managerId,manager_id.is.null')
                .order('created_at', ascending: false);
            pendingEmployees = List<Map<String, dynamic>>.from(response);
          }
          
          debugPrint('Found ${pendingEmployees.length} employees with pending_approval status');
          
          // Convert employees to approval format
          for (var emp in pendingEmployees) {
            final empId = emp['id'] as String;
            final empManagerId = emp['manager_id'] as String?;
            
            // Determine manager_id for the approval
            String? approvalManagerId = empManagerId;
            if (approvalManagerId == null) {
              // If no manager assigned, use the current manager (or find default)
              if (userRole == 'manager') {
                approvalManagerId = managerId;
              } else {
                // Find default manager for admins
                final defaultManager = await _supabase
                    .from('employees')
                    .select('id')
                    .or('role.eq.manager,role.eq.admin')
                    .eq('account_status', 'active')
                    .order('created_at', ascending: true)
                    .limit(1)
                    .maybeSingle();
                
                if (defaultManager != null) {
                  approvalManagerId = defaultManager['id'] as String;
                }
              }
            }
            
            // Create approval object in the format expected by the UI
            approvals.add({
              'id': empId, // Use employee ID as approval ID (we'll handle this in approve/reject)
              'employee_id': empId,
              'manager_id': approvalManagerId ?? managerId,
              'status': 'pending',
              'requested_at': emp['created_at'] ?? DateTime.now().toIso8601String(),
              'employee': emp,
            });
          }
        } catch (e) {
          debugPrint('Error loading pending employees: $e');
        }
        
        setState(() => _pendingApprovals = approvals);
        debugPrint('Set ${_pendingApprovals.length} pending approvals in state');
      }
    } catch (e) {
      debugPrint('Error loading pending approvals: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading approvals: ${e.toString()}')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _approveEmployee(String approvalId, String employeeId) async {
    try {
      await _approvalService.approveEmployee(approvalId, employeeId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Employee approved successfully'),
            backgroundColor: Colors.green,
          ),
        );
        _loadPendingApprovals();
      }
    } catch (e) {
      debugPrint('Error approving employee: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error approving employee: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _rejectEmployee(String approvalId, String employeeId) async {
    final reasonController = TextEditingController();
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Employee Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a reason for rejection:'),
            SizedBox(height: 2.h),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Rejection Reason',
                hintText: 'Enter reason for rejection...',
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true && reasonController.text.trim().isNotEmpty) {
      try {
        await _approvalService.rejectEmployee(
          approvalId,
          employeeId,
          reasonController.text.trim(),
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Employee rejected'),
              backgroundColor: Colors.orange,
            ),
          );
          _loadPendingApprovals();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error rejecting employee: ${e.toString()}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Employee Approvals'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadPendingApprovals,
              child: _pendingApprovals.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 64.sp,
                            color: Colors.grey[400],
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            'No pending approvals',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            'All employee accounts have been reviewed',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey[600],
                                ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.all(4.w),
                      itemCount: _pendingApprovals.length,
                      itemBuilder: (context, index) {
                        final approval = _pendingApprovals[index];
                        // Handle both formats: from pending_approvals table or directly from employees
                        final employeeData = approval['employee'] as Map<String, dynamic>? ?? approval;
                        final employee = UserModel.fromJson(employeeData);
                        // Use employee_id as approvalId if id is not available
                        final approvalId = approval['id'] as String? ?? approval['employee_id'] as String;

                        return Card(
                          margin: EdgeInsets.only(bottom: 2.h),
                          child: Padding(
                            padding: EdgeInsets.all(4.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      child: Text(
                                        (employee.fullName ?? employee.email)[0].toUpperCase(),
                                      ),
                                    ),
                                    SizedBox(width: 3.w),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            employee.fullName ?? 'No Name',
                                            style: Theme.of(context).textTheme.titleMedium,
                                          ),
                                          Text(
                                            employee.email,
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 2.h),
                                if (employee.department != null)
                                  Text(
                                    'Department: ${employee.department}',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                SizedBox(height: 1.h),
                                Text(
                                  'Requested: ${_formatDate(approval['requested_at'])}',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Colors.grey[600],
                                      ),
                                ),
                                SizedBox(height: 2.h),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _rejectEmployee(
                                          approvalId,
                                          employee.id,
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.red,
                                        ),
                                        child: const Text('Reject'),
                                      ),
                                    ),
                                    SizedBox(width: 2.w),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => _approveEmployee(
                                          approvalId,
                                          employee.id,
                                        ),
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

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }
}
