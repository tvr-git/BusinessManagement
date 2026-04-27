import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import '../../providers/auth_provider.dart';
import '../../services/leave_service.dart';
import '../../services/task_service.dart';
import '../../services/communication_service.dart';
import '../../services/activity_service.dart';
import '../../services/team_service.dart';
import '../../models/activity_model.dart';
import '../../utils/company_branding.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/quick_action_grid.dart';
import '../../widgets/recent_activity_item.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final RefreshController _refreshController = RefreshController(initialRefresh: false);
  final LeaveService _leaveService = LeaveService();
  final TaskService _taskService = TaskService();
  final CommunicationService _communicationService = CommunicationService();
  final ActivityService _activityService = ActivityService();

  int _pendingLeaves = 0;
  int _activeTasks = 0;
  int _unreadMessages = 0;
  int _upcomingDeadlines = 0;
  List<ActivityModel> _recentActivities = [];

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?.id;
    final userRole = authProvider.currentUser?.role;

    if (userId == null) return;

    try {
      int pendingLeaves;
      int activeTasks;
      int unreadMessages;
      int upcomingDeadlines;
      
      // For managers/admins: show team statistics
      // For employees: show personal statistics
      if (userRole == 'manager' || userRole == 'admin') {
        // Team statistics for managers
        final teamLeaves = await _leaveService.getPendingTeamLeaves(userId);
        pendingLeaves = teamLeaves.length;
        
        // Get team member IDs for task counts
        final teamService = TeamService();
        final teamMembers = await teamService.getTeamMembers(userId);
        final teamMemberIds = teamMembers.map((e) => e.id).toList();
        
        if (teamMemberIds.isNotEmpty) {
          activeTasks = await _taskService.getTeamActiveTasksCount(teamMemberIds);
          upcomingDeadlines = await _taskService.getTeamUpcomingDeadlinesCount(teamMemberIds);
        } else {
          activeTasks = 0;
          upcomingDeadlines = 0;
        }
        
        unreadMessages = await _communicationService.getUnreadMessagesCount(userId);
      } else {
        // Personal statistics for employees
        pendingLeaves = await _leaveService.getPendingLeavesCount(userId);
        activeTasks = await _taskService.getActiveTasksCount(userId);
        unreadMessages = await _communicationService.getUnreadMessagesCount(userId);
        upcomingDeadlines = await _taskService.getUpcomingDeadlinesCount(userId);
      }
      
      final activities = await _activityService.getRecentActivities(userId, limit: 5);

      if (!mounted) return;
      setState(() {
        _pendingLeaves = pendingLeaves;
        _activeTasks = activeTasks;
        _unreadMessages = unreadMessages;
        _upcomingDeadlines = upcomingDeadlines;
        _recentActivities = activities;
      });
    } catch (e) {
      debugPrint('Error loading statistics: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: ${e.toString()}')),
        );
      }
    }
  }

  void _onRefresh() async {
    await _loadStatistics();
    _refreshController.refreshCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final userCompany = authProvider.currentUser?.company;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              authProvider.currentUser?.fullName ?? 'User',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              // Navigate to notifications
            },
          ),
        ],
      ),
      body: SmartRefresher(
        controller: _refreshController,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(4.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Statistics Cards
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 1.5.h, horizontal: 3.w),
                margin: EdgeInsets.only(bottom: 2.h),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Image.asset(
                      CompanyBranding.logoForCompany(userCompany),
                      height: 4.h,
                      fit: BoxFit.contain,
                    ),
                    SizedBox(width: 2.w),
                    Text(
                      CompanyBranding.normalizeCompany(userCompany),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Pending Leaves',
                      value: _pendingLeaves.toString(),
                      icon: Icons.calendar_today_outlined,
                      color: Colors.orange,
                    ),
                  ),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: StatCard(
                      title: 'Active Tasks',
                      value: _activeTasks.toString(),
                      icon: Icons.task_outlined,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 2.h),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Unread Messages',
                      value: _unreadMessages.toString(),
                      icon: Icons.message_outlined,
                      color: Colors.green,
                    ),
                  ),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: StatCard(
                      title: 'Upcoming Deadlines',
                      value: _upcomingDeadlines.toString(),
                      icon: Icons.schedule_outlined,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4.h),
              // Quick Actions
              Text(
                'Quick Actions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              SizedBox(height: 2.h),
              const QuickActionGrid(),
              SizedBox(height: 4.h),
              // Recent Activity
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Activity',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  TextButton(
                    onPressed: () {
                      // View all activities - could navigate to a full activity screen
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              SizedBox(height: 2.h),
              // Recent Activity List
              _recentActivities.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(4.h),
                      child: Center(
                        child: Text(
                          'No recent activity',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey[600],
                              ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _recentActivities.length,
                      itemBuilder: (context, index) {
                        final activity = _recentActivities[index];
                        return RecentActivityItem(
                          title: activity.title,
                          subtitle: activity.subtitle,
                          time: activity.timeAgo,
                          icon: activity.icon,
                          color: activity.color,
                          onTap: () {
                            // Navigate based on activity type
                            if (activity.type == ActivityType.leaveApproved ||
                                activity.type == ActivityType.leaveRejected ||
                                activity.type == ActivityType.leaveRequested) {
                              context.go('/main/leave');
                            } else if (activity.type == ActivityType.taskAssigned ||
                                activity.type == ActivityType.taskCompleted) {
                              context.go('/main/tasks');
                            } else if (activity.type == ActivityType.messageReceived) {
                              context.go('/main/communication');
                            }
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

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }
}
