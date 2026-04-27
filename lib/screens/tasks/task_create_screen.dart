import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:uuid/uuid.dart';
import '../../providers/auth_provider.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../services/task_service.dart';
import '../../services/user_service.dart';
import '../../utils/validators.dart';

class TaskCreateScreen extends StatefulWidget {
  const TaskCreateScreen({super.key});

  @override
  State<TaskCreateScreen> createState() => _TaskCreateScreenState();
}

class _TaskCreateScreenState extends State<TaskCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final TaskService _taskService = TaskService();
  final UserService _userService = UserService();
  final _uuid = const Uuid();
  
  TaskPriority _priority = TaskPriority.medium;
  DateTime? _dueDate;
  String? _assignedTo;
  List<UserModel> _employees = [];
  bool _isLoading = false;
  bool _isLoadingEmployees = false;

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    setState(() => _isLoadingEmployees = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;
      final currentUserId = currentUser?.id;
      final userRole = currentUser?.role;
      
      // Get all employees
      final allEmployees = await _userService.getEmployees();
      
      // Filter employees based on role:
      // - Employees can only assign to other employees (not managers/admins)
      // - Managers and admins can assign to anyone
      List<UserModel> filteredEmployees;
      if (userRole == 'employee') {
        // Employees can only assign to other employees
        filteredEmployees = allEmployees.where((emp) => 
          emp.role == 'employee' && emp.id != currentUserId
        ).toList();
        debugPrint('Employee user: Filtered to ${filteredEmployees.length} employees (excluding managers/admins)');
      } else {
        // Managers and admins can assign to anyone except themselves
        filteredEmployees = allEmployees.where((emp) => 
          emp.id != currentUserId
        ).toList();
        debugPrint('Manager/Admin user: Showing ${filteredEmployees.length} employees');
      }
      
      // Set default to current user if no filtered employees, otherwise first employee
      if (currentUserId != null) {
        if (filteredEmployees.isEmpty) {
          _assignedTo = currentUserId;
        } else {
          _assignedTo = filteredEmployees.first.id;
        }
      }

      if (!mounted) return;
      setState(() {
        _employees = filteredEmployees;
        _isLoadingEmployees = false;
      });
    } catch (e) {
      debugPrint('Error loading employees: $e');
      if (mounted) {
        setState(() => _isLoadingEmployees = false);
      }
    }
  }

  Future<void> _submitTask() async {
    debugPrint('Submit task button clicked');
    
    if (!_formKey.currentState!.validate()) {
      debugPrint('Form validation failed');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      
      debugPrint('User ID: $userId');
      
      if (userId == null) {
        debugPrint('User ID is null');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please log in again')),
          );
        }
        return;
      }

      // Generate proper UUID
      final taskId = _uuid.v4();
      
      debugPrint('Creating task with ID: $taskId');
      debugPrint('Assigned to: ${_assignedTo ?? userId}');
      
      final task = TaskModel(
        id: taskId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        assignedTo: _assignedTo ?? userId,
        assignedBy: userId,
        priority: _priority,
        status: TaskStatus.pending,
        dueDate: _dueDate,
        location: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      debugPrint('Task model created, calling service...');
      await _taskService.createTask(task);
      debugPrint('Task created successfully');

      if (mounted) {
        Navigator.pop(context, true); // Pass true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task created successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('Error creating task: $e');
      debugPrint('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Task'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(4.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Task Title',
                  hintText: 'Enter task title',
                ),
                validator: Validators.required,
              ),
              SizedBox(height: 2.h),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter task description',
                ),
                maxLines: 4,
              ),
              SizedBox(height: 2.h),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  hintText: 'Enter location (optional)',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              SizedBox(height: 2.h),
              // Assign To Selection
              if (_isLoadingEmployees)
                const Center(child: CircularProgressIndicator())
              else
                DropdownButtonFormField<String>(
                  value: _assignedTo,
                  decoration: const InputDecoration(
                    labelText: 'Assign To',
                    prefixIcon: Icon(Icons.person_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _employees.map((user) {
                    return DropdownMenuItem(
                      value: user.id,
                      child: Text(user.fullName ?? user.email),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => _assignedTo = value);
                  },
                ),
              SizedBox(height: 2.h),
              // Priority Selection
              Text(
                'Priority',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: 1.h),
              Wrap(
                spacing: 2.w,
                children: TaskPriority.values.map((priority) {
                  final isSelected = _priority == priority;
                  return ChoiceChip(
                    label: Text(_getPriorityLabel(priority)),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() => _priority = priority);
                    },
                  );
                }).toList(),
              ),
              SizedBox(height: 2.h),
              // Due Date Selection
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    setState(() => _dueDate = date);
                  }
                },
                child: Container(
                  padding: EdgeInsets.all(4.w),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Due Date',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          SizedBox(height: 0.5.h),
                          Text(
                            _dueDate != null
                                ? '${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}'
                                : 'Select date (optional)',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
                      Icon(Icons.calendar_today, color: Colors.grey[600]),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 4.h),
              ElevatedButton(
                onPressed: _isLoading ? null : _submitTask,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 2.h),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Create Task'),
              ),
            ],
          ),
        ),
      ),
    );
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

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }
}
