import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import '../../providers/auth_provider.dart';
import '../../services/communication_service.dart';
import '../../services/user_service.dart';
import '../../services/team_service.dart';
import '../../models/user_model.dart';

class ComposeMessageScreen extends StatefulWidget {
  final String? recipientId;
  final String? recipientName;

  const ComposeMessageScreen({
    super.key,
    this.recipientId,
    this.recipientName,
  });

  @override
  State<ComposeMessageScreen> createState() => _ComposeMessageScreenState();
}

class _ComposeMessageScreenState extends State<ComposeMessageScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();
  final CommunicationService _communicationService = CommunicationService();
  final UserService _userService = UserService();
  final TeamService _teamService = TeamService();
  
  List<UserModel> _employees = [];
  UserModel? _selectedRecipient;
  bool _isLoading = false;
  bool _isLoadingEmployees = true;

  @override
  void initState() {
    super.initState();
    if (widget.recipientId != null) {
      _loadRecipient();
    } else {
      _loadEmployees();
    }
  }

  Future<void> _loadRecipient() async {
    if (widget.recipientId != null) {
      final user = await _userService.getEmployeeById(widget.recipientId!);
      setState(() {
        _selectedRecipient = user;
        _isLoadingEmployees = false;
      });
    }
  }

  Future<void> _loadEmployees() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      final userRole = authProvider.currentUser?.role;
      
      List<UserModel> employees;
      
      if (userRole == 'admin') {
        // Admins can message anyone
        employees = await _userService.getEmployees();
      } else if (userRole == 'manager') {
        // Managers can message their team members + other managers/admins
        final teamMembers = await _teamService.getTeamMembers(userId!);
        final managers = await _teamService.getManagers();
        
        // Combine team members and managers, remove duplicates
        final allUsers = <String, UserModel>{};
        for (var member in teamMembers) {
          allUsers[member.id] = member;
        }
        for (var manager in managers) {
          if (manager.id != userId) {
            allUsers[manager.id] = manager;
          }
        }
        employees = allUsers.values.toList();
      } else {
        // Employees can only message their team members (including manager)
        final manager = await _teamService.getManager(userId!);
        final teamMembers = await _teamService.getTeamMembers(
          manager?.id ?? userId,
        );
        
        // Include manager in the list
        final allUsers = <String, UserModel>{};
        if (manager != null) {
          allUsers[manager.id] = manager;
        }
        for (var member in teamMembers) {
          if (member.id != userId) {
            allUsers[member.id] = member;
          }
        }
        employees = allUsers.values.toList();
      }
      
      setState(() {
        _employees = employees;
        _isLoadingEmployees = false;
      });
    } catch (e) {
      debugPrint('Error loading employees: $e');
      setState(() => _isLoadingEmployees = false);
    }
  }

  Future<void> _sendMessage() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRecipient == null && widget.recipientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a recipient')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      if (userId == null) return;

      await _communicationService.sendMessage(
        senderId: userId,
        receiverId: widget.recipientId ?? _selectedRecipient!.id,
        content: _contentController.text.trim(),
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message sent successfully')),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compose Message'),
      ),
      body: _isLoadingEmployees
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(4.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Recipient Selection
                    if (widget.recipientId == null) ...[
                      Text(
                        'To',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: 1.h),
                      DropdownButtonFormField<UserModel>(
                        value: _selectedRecipient,
                        decoration: const InputDecoration(
                          hintText: 'Select recipient',
                          border: OutlineInputBorder(),
                        ),
                        items: _employees.map((user) {
                          return DropdownMenuItem(
                            value: user,
                            child: Text(user.fullName ?? user.email),
                          );
                        }).toList(),
                        onChanged: (user) {
                          setState(() => _selectedRecipient = user);
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Please select a recipient';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 3.h),
                    ] else ...[
                      Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundImage: _selectedRecipient?.profilePhotoUrl != null
                                ? NetworkImage(_selectedRecipient!.profilePhotoUrl!)
                                : null,
                            child: _selectedRecipient?.profilePhotoUrl == null
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          title: Text(
                            widget.recipientName ?? _selectedRecipient?.fullName ?? 'Unknown',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          subtitle: Text(_selectedRecipient?.email ?? ''),
                        ),
                      ),
                      SizedBox(height: 2.h),
                    ],
                    // Message Content
                    Text(
                      'Message',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SizedBox(height: 1.h),
                    TextFormField(
                      controller: _contentController,
                      decoration: const InputDecoration(
                        hintText: 'Type your message...',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 8,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a message';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 4.h),
                    // Send Button
                    ElevatedButton(
                      onPressed: _isLoading ? null : _sendMessage,
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 2.h),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Send Message'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }
}
