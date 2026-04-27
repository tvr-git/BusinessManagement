import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import '../../providers/auth_provider.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import '../../widgets/task_item.dart';
import 'task_create_screen.dart';
import 'task_detail_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TaskService _taskService = TaskService();
  List<TaskModel> _tasks = [];
  bool _isLoading = true;
  String _filterStatus = 'all'; // all, pending, in_progress, completed

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      if (userId != null) {
        debugPrint('Loading tasks for user: $userId');
        final tasks = await _taskService.getUserTasks(userId);
        debugPrint('Loaded ${tasks.length} tasks');
        setState(() {
          _tasks = tasks;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Error loading tasks: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<TaskModel> get _filteredTasks {
    if (_filterStatus == 'all') return _tasks;
    return _tasks.where((task) => task.status.name == _filterStatus).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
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
              onRefresh: _loadTasks,
              child: _filteredTasks.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(8.h),
                        child: Column(
                          children: [
                            Icon(
                              Icons.task_outlined,
                              size: 64.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              'No tasks found',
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
                      itemCount: _filteredTasks.length,
                      itemBuilder: (context, index) {
                            return TaskItem(
                            task: _filteredTasks[index],
                            onTap: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TaskDetailScreen(
                                    task: _filteredTasks[index],
                                  ),
                                ),
                              );
                              if (mounted && result == true) {
                                await _loadTasks();
                              }
                            },
                          );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TaskCreateScreen(),
            ),
          ).then((result) {
            if (result == true) {
              _loadTasks();
            }
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('New Task'),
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
            'Filter Tasks',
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
            title: const Text('In Progress'),
            value: 'in_progress',
            groupValue: _filterStatus,
            onChanged: (value) {
              setState(() => _filterStatus = value!);
              Navigator.pop(context);
            },
          ),
          RadioListTile<String>(
            title: const Text('Completed'),
            value: 'completed',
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
