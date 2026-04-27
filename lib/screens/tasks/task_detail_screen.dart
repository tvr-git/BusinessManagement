import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../services/task_service.dart';
import '../../services/user_service.dart';

class TaskDetailScreen extends StatefulWidget {
  final TaskModel task;

  const TaskDetailScreen({super.key, required this.task});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late TaskModel _task;
  final TaskService _taskService = TaskService();
  final UserService _userService = UserService();
  bool _isLoading = false;
  UserModel? _assignedToUser;
  UserModel? _assignedByUser;
  bool _isLoadingUsers = true;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _loadUserNames();
  }

  Future<void> _loadUserNames() async {
    setState(() => _isLoadingUsers = true);
    try {
      // Load both assigned to and assigned by users in parallel
      final results = await Future.wait([
        _userService.getEmployeeById(_task.assignedTo),
        _userService.getEmployeeById(_task.assignedBy),
      ]);
      
      if (mounted) {
        setState(() {
          _assignedToUser = results[0];
          _assignedByUser = results[1];
          _isLoadingUsers = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading user names: $e');
      if (mounted) {
        setState(() => _isLoadingUsers = false);
      }
    }
  }

  String _getDisplayName(UserModel? user, String userId) {
    if (user == null) {
      // Extract name from email if user not loaded
      final emailParts = userId.split('@');
      if (emailParts.isNotEmpty && emailParts[0].contains('.')) {
        return emailParts[0].replaceAll('.', ' ').split(' ')
            .map((word) => word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
            .join(' ');
      }
      return 'Loading...';
    }
    
    if (user.fullName != null && user.fullName!.trim().isNotEmpty) {
      return user.fullName!;
    }
    
    if (user.email != null && user.email!.trim().isNotEmpty) {
      return user.email!;
    }
    
    return userId.substring(0, 8) + '...';
  }

  Future<void> _updateStatus(TaskStatus status) async {
    setState(() => _isLoading = true);
    try {
      final updatedTask = TaskModel(
        id: _task.id,
        title: _task.title,
        description: _task.description,
        assignedTo: _task.assignedTo,
        assignedBy: _task.assignedBy,
        priority: _task.priority,
        status: status,
        dueDate: _task.dueDate,
        location: _task.location,
        attachments: _task.attachments,
        createdAt: _task.createdAt,
        updatedAt: DateTime.now(),
        completedAt: status == TaskStatus.completed ? DateTime.now() : _task.completedAt,
      );
      await _taskService.updateTask(updatedTask);
      setState(() => _task = updatedTask);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteTask() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await _taskService.deleteTask(_task.id);
      debugPrint('Task ${_task.id} deleted successfully');
      
      // Wait a moment to ensure deletion is committed
      await Future.delayed(const Duration(milliseconds: 200));
      
      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate deletion
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error deleting task: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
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
    final authProvider = Provider.of<AuthProvider>(context);
    final canEdit = authProvider.currentUser?.id == _task.assignedTo ||
        authProvider.currentUser?.id == _task.assignedBy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: [
          if (canEdit)
            PopupMenuButton(
              itemBuilder: (context) => [
                if (_task.status != TaskStatus.completed) ...[
                  const PopupMenuItem(
                    value: 'in_progress',
                    child: Text('Mark as In Progress'),
                  ),
                  const PopupMenuItem(
                    value: 'completed',
                    child: Text('Mark as Completed'),
                  ),
                ],
                if (_task.status == TaskStatus.pending)
                  const PopupMenuItem(
                    value: 'cancel',
                    child: Text('Cancel Task'),
                  ),
                if (authProvider.currentUser?.id == _task.assignedBy)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete Task', style: TextStyle(color: Colors.red)),
                  ),
              ],
              onSelected: (value) {
                if (value == 'in_progress') {
                  _updateStatus(TaskStatus.inProgress);
                } else if (value == 'completed') {
                  _updateStatus(TaskStatus.completed);
                } else if (value == 'cancel') {
                  _updateStatus(TaskStatus.cancelled);
                } else if (value == 'delete') {
                  _deleteTask();
                }
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(4.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Text(
              _task.title,
              style: Theme.of(context).textTheme.displaySmall,
            ),
            SizedBox(height: 2.h),
            // Status Badge
            Container(
              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
              decoration: BoxDecoration(
                color: _getStatusColor(_task.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _getStatusLabel(_task.status),
                style: TextStyle(
                  color: _getStatusColor(_task.status),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(height: 3.h),
            // Description
            if (_task.description != null) ...[
              Text(
                'Description',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: 1.h),
              Text(_task.description!),
              SizedBox(height: 3.h),
            ],
            // Details
            _buildDetailRow(
              Icons.flag_outlined,
              'Priority',
              _getPriorityLabel(_task.priority),
              _getPriorityColor(_task.priority),
            ),
            SizedBox(height: 2.h),
            if (_task.dueDate != null)
              _buildDetailRow(
                Icons.calendar_today_outlined,
                'Due Date',
                DateFormat('MMM dd, yyyy').format(_task.dueDate!),
                _task.isOverdue ? Colors.red : Colors.grey,
              ),
            if (_task.dueDate != null) SizedBox(height: 2.h),
            if (_task.location != null)
              _buildDetailRow(
                Icons.location_on_outlined,
                'Location',
                _task.location!,
                Colors.grey,
              ),
            if (_task.location != null) SizedBox(height: 2.h),
            _buildDetailRow(
              Icons.person_outlined,
              'Assigned To',
              _isLoadingUsers 
                  ? 'Loading...' 
                  : _getDisplayName(_assignedToUser, _task.assignedTo),
              Colors.grey,
            ),
            SizedBox(height: 2.h),
            _buildDetailRow(
              Icons.person_add_outlined,
              'Assigned By',
              _isLoadingUsers 
                  ? 'Loading...' 
                  : _getDisplayName(_assignedByUser, _task.assignedBy),
              Colors.grey,
            ),
            SizedBox(height: 2.h),
            _buildDetailRow(
              Icons.access_time_outlined,
              'Created',
              DateFormat('MMM dd, yyyy').format(_task.createdAt),
              Colors.grey,
            ),
            if (_task.completedAt != null) ...[
              SizedBox(height: 2.h),
              _buildDetailRow(
                Icons.check_circle_outlined,
                'Completed',
                DateFormat('MMM dd, yyyy').format(_task.completedAt!),
                Colors.green,
              ),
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

  String _getStatusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return 'Pending';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.completed:
        return 'Completed';
      case TaskStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color _getStatusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending:
        return Colors.orange;
      case TaskStatus.inProgress:
        return Colors.blue;
      case TaskStatus.completed:
        return Colors.green;
      case TaskStatus.cancelled:
        return Colors.grey;
    }
  }

  String _getPriorityLabel(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
      case TaskPriority.urgent:
        return 'Urgent';
    }
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return Colors.green;
      case TaskPriority.medium:
        return Colors.blue;
      case TaskPriority.high:
        return Colors.orange;
      case TaskPriority.urgent:
        return Colors.red;
    }
  }
}
