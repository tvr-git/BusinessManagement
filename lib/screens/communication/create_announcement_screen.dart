import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import '../../providers/auth_provider.dart';
import '../../services/communication_service.dart';
import '../../services/team_service.dart';
import '../../utils/validators.dart';

class CreateAnnouncementScreen extends StatefulWidget {
  const CreateAnnouncementScreen({super.key});

  @override
  State<CreateAnnouncementScreen> createState() => _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState extends State<CreateAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final CommunicationService _communicationService = CommunicationService();
  final TeamService _teamService = TeamService();
  bool _isLoading = false;

  Future<void> _createAnnouncement() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      final userRole = authProvider.currentUser?.role;
      
      if (userId == null) return;
      
      // Check if user is admin or manager
      if (userRole != 'admin' && userRole != 'manager') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Only managers and admins can create announcements'),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      // Create announcement in announcements table
      await _communicationService.createAnnouncement(
        createdBy: userId,
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
      );
      
      // Also send as messages to team members
      if (userRole == 'manager') {
        // Send to manager's team
        await _communicationService.sendTeamAnnouncement(
          managerId: userId,
          senderId: userId,
          content: '${_titleController.text.trim()}\n\n${_contentController.text.trim()}',
        );
      } else if (userRole == 'admin') {
        // Admins can send to all employees
        // Get all managers and send to their teams
        final managers = await _teamService.getManagers();
        for (var manager in managers) {
          try {
            await _communicationService.sendTeamAnnouncement(
              managerId: manager.id,
              senderId: userId,
              content: '${_titleController.text.trim()}\n\n${_contentController.text.trim()}',
            );
          } catch (e) {
            debugPrint('Error sending to team ${manager.id}: $e');
          }
        }
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Announcement created and sent successfully')),
        );
      }
    } catch (e) {
      debugPrint('Error creating announcement: $e');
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
        title: const Text('Create Announcement'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(4.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Title',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: 1.h),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  hintText: 'Enter announcement title',
                  border: OutlineInputBorder(),
                ),
                validator: Validators.required,
              ),
              SizedBox(height: 3.h),
              Text(
                'Content',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: 1.h),
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(
                  hintText: 'Enter announcement content',
                  border: OutlineInputBorder(),
                ),
                maxLines: 10,
                validator: Validators.required,
              ),
              SizedBox(height: 4.h),
              ElevatedButton(
                onPressed: _isLoading ? null : _createAnnouncement,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 2.h),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Create Announcement'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }
}
