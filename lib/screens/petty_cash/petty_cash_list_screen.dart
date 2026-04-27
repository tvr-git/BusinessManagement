import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../models/petty_cash_model.dart';
import '../../services/petty_cash_service.dart';
import 'petty_cash_request_screen.dart';
import 'petty_cash_detail_screen.dart';

class PettyCashListScreen extends StatefulWidget {
  const PettyCashListScreen({super.key});

  @override
  State<PettyCashListScreen> createState() => _PettyCashListScreenState();
}

class _PettyCashListScreenState extends State<PettyCashListScreen> {
  final PettyCashService _service = PettyCashService();
  List<PettyCashModel> _requests = [];
  bool _isLoading = true;
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      if (userId != null) {
        final requests = await _service.getUserRequests(userId);
        setState(() => _requests = requests);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading requests: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<PettyCashModel> get _filteredRequests {
    if (_filterStatus == 'all') return _requests;
    return _requests.where((r) => r.status.name == _filterStatus).toList();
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
        title: const Text('Petty Cash Requests'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (context) => _buildFilterSheet(),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadRequests,
              child: _filteredRequests.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(8.h),
                        child: Column(
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 64.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              'No requests found',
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
                      itemCount: _filteredRequests.length,
                      itemBuilder: (context, index) {
                        final request = _filteredRequests[index];
                        return Card(
                          margin: EdgeInsets.only(bottom: 2.h),
                          child: ListTile(
                            leading: Container(
                              padding: EdgeInsets.all(2.w),
                              decoration: BoxDecoration(
                                color: _getStatusColor(request.status).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.account_balance_wallet,
                                color: _getStatusColor(request.status),
                                size: 24.sp,
                              ),
                            ),
                            title: Text(
                              '${request.category} - \$${request.amount.toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: 0.5.h),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 2.w,
                                    vertical: 0.5.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(request.status).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _getStatusLabel(request.status),
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      color: _getStatusColor(request.status),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 0.5.h),
                                Text(
                                  DateFormat('MMM dd, yyyy').format(request.createdAt),
                                  style: TextStyle(fontSize: 10.sp, color: Colors.grey),
                                ),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PettyCashDetailScreen(request: request),
                                ),
                              );
                              if (result == true && mounted) {
                                await _loadRequests();
                              }
                            },
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const PettyCashRequestScreen(),
            ),
          );
          if (result == true && mounted) {
            await _loadRequests();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('New Request'),
      ),
    );
  }

  Widget _buildFilterSheet() {
    return Container(
      padding: EdgeInsets.all(4.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter Requests',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SizedBox(height: 2.h),
          RadioListTile<String>(
            title: const Text('All'),
            value: 'all',
            groupValue: _filterStatus,
            onChanged: (value) {
              setState(() => _filterStatus = value!);
              Navigator.pop(context);
            },
          ),
          RadioListTile<String>(
            title: const Text('Pending'),
            value: 'pending',
            groupValue: _filterStatus,
            onChanged: (value) {
              setState(() => _filterStatus = value!);
              Navigator.pop(context);
            },
          ),
          RadioListTile<String>(
            title: const Text('Approved'),
            value: 'approved',
            groupValue: _filterStatus,
            onChanged: (value) {
              setState(() => _filterStatus = value!);
              Navigator.pop(context);
            },
          ),
          RadioListTile<String>(
            title: const Text('Rejected'),
            value: 'rejected',
            groupValue: _filterStatus,
            onChanged: (value) {
              setState(() => _filterStatus = value!);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
