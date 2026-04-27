import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/communication_service.dart';
import '../../services/user_service.dart';
import '../../services/team_service.dart';
import '../../models/user_model.dart';
import 'conversation_screen.dart';
import 'compose_message_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final CommunicationService _communicationService = CommunicationService();
  final UserService _userService = UserService();
  final TeamService _teamService = TeamService();
  List<Map<String, dynamic>> _conversations = [];
  Map<String, UserModel> _userCache = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      final userRole = authProvider.currentUser?.role;
      
      debugPrint('Loading conversations for user: $userId, role: $userRole');
      
      if (userId != null) {
        List<Map<String, dynamic>> conversations;
        
        // Managers/admins can see team/organization conversations.
        if (userRole == 'manager' || userRole == 'admin') {
          // For managers: use getConversations which already includes all their messages
          conversations = await _communicationService.getConversations(userId);
          debugPrint('Manager loaded ${conversations.length} conversations');
          
          // Also get team messages to ensure we have all team conversations
          final teamMessages = await _communicationService.getTeamMessages(userId);
          debugPrint('Manager has ${teamMessages.length} team messages');
          
          // Merge with team conversations if needed
          final conversationMap = <String, Map<String, dynamic>>{};
          
          // Add existing conversations
          for (var conv in conversations) {
            final otherUserId = conv['other_user_id'] as String;
            conversationMap[otherUserId] = conv;
          }
          
          // Add any missing team conversations
          for (var message in teamMessages) {
            final otherUserId = message['sender_id'] == userId
                ? message['receiver_id'] as String
                : message['sender_id'] as String;
            
            if (!conversationMap.containsKey(otherUserId)) {
              conversationMap[otherUserId] = {
                'other_user_id': otherUserId,
                'last_message': message['content'],
                'last_message_time': message['created_at'],
                'is_read': message['is_read'] ?? false,
                'unread_count': 0,
              };
            }
          }
          
          conversations = conversationMap.values.toList()
            ..sort((a, b) => DateTime.parse(b['last_message_time'] as String)
                .compareTo(DateTime.parse(a['last_message_time'] as String)));
        } else {
          // Regular employees: only their conversations (with team members)
          // Get all conversations first
          final allConversations = await _communicationService.getConversations(userId);
          
          // Get team members for the employee
          final manager = await _teamService.getManager(userId);
          List<UserModel> teamMembers = [];
          
          if (manager != null) {
            teamMembers = await _teamService.getTeamMembers(manager.id);
            debugPrint('Employee has manager: ${manager.fullName} (${manager.id})');
            debugPrint('Employee has ${teamMembers.length} team members');
          } else {
            // If no manager assigned, try to find any manager/admin who sent messages
            debugPrint('Employee has no manager assigned');
          }
          
          // Create set of team member IDs (including manager)
          final teamMemberIds = <String>{};
          if (manager != null) {
            teamMemberIds.add(manager.id);
            debugPrint('Added manager ${manager.id} to team member IDs');
          }
          for (var member in teamMembers) {
            teamMemberIds.add(member.id);
            debugPrint('Added team member ${member.id} to team member IDs');
          }
          
          debugPrint('Total team member IDs: ${teamMemberIds.length}');
          debugPrint('Total conversations before filtering: ${allConversations.length}');
          
          // If employee has team members, filter conversations
          // Otherwise show all conversations (for employees without manager assignment)
          if (teamMemberIds.isNotEmpty) {
            conversations = allConversations.where((conv) {
              final otherUserId = conv['other_user_id'] as String;
              final shouldShow = teamMemberIds.contains(otherUserId);
              if (!shouldShow) {
                debugPrint('Hiding conversation with $otherUserId (not in team)');
              }
              return shouldShow;
            }).toList();
            debugPrint('Filtered to ${conversations.length} conversations for employee');
          } else {
            // No team assigned, show all conversations
            debugPrint('No team assigned, showing all ${allConversations.length} conversations');
            conversations = allConversations;
          }
          
          // Debug: Log all conversation partner IDs
          for (var conv in allConversations) {
            debugPrint('Conversation with: ${conv['other_user_id']}');
          }
        }
        
        debugPrint('Total conversations to display: ${conversations.length}');
        
        // Load user details for each conversation
        // Load all users in parallel for better performance
        final userIdsToLoad = <String>{};
        for (var conv in conversations) {
          final otherUserId = conv['other_user_id'] as String;
          if (!_userCache.containsKey(otherUserId) && otherUserId.isNotEmpty) {
            userIdsToLoad.add(otherUserId);
          }
        }
        
        // Load all users at once
        if (userIdsToLoad.isNotEmpty) {
          try {
            debugPrint('Loading ${userIdsToLoad.length} users for conversations');
            // Load users in batch
            for (var userId in userIdsToLoad) {
              try {
                final user = await _userService.getEmployeeById(userId);
                if (user != null) {
                  _userCache[userId] = user;
                  debugPrint('Loaded user: ${user.fullName ?? user.email} (ID: $userId)');
                } else {
                  debugPrint('User not found for ID: $userId');
                }
              } catch (e) {
                debugPrint('Error loading user $userId: $e');
              }
            }
          } catch (e) {
            debugPrint('Error loading users: $e');
          }
        }
        
        // Ensure we have user info for all conversations before setting state
        // Reload any missing users
        for (var conv in conversations) {
          final otherUserId = conv['other_user_id'] as String;
          if (!_userCache.containsKey(otherUserId) || _userCache[otherUserId] == null) {
            debugPrint('Missing user cache for $otherUserId, loading now...');
            try {
              final user = await _userService.getEmployeeById(otherUserId);
              if (user != null) {
                _userCache[otherUserId] = user;
                debugPrint('Loaded missing user: ${user.fullName ?? user.email}');
              }
            } catch (e) {
              debugPrint('Failed to load user $otherUserId: $e');
            }
          }
        }
        
        if (!mounted) return;
        setState(() {
          _conversations = conversations;
        });
        
        debugPrint('User cache now has ${_userCache.length} users');
      }
    } catch (e) {
      debugPrint('Error loading conversations: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading messages: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getDisplayName(UserModel? user, String userId) {
    if (user == null) return 'Loading...';
    
    // Try fullName first, then email, then fallback to partial ID
    if (user.fullName != null && user.fullName!.trim().isNotEmpty) {
      return user.fullName!;
    }
    
    if (user.email != null && user.email!.trim().isNotEmpty) {
      // Extract name from email if fullName is missing
      final emailParts = user.email!.split('@');
      if (emailParts.isNotEmpty) {
        return emailParts[0].replaceAll('.', ' ').split(' ')
            .map((word) => word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
            .join(' ');
      }
      return user.email!;
    }
    
    // Last resort: show partial ID
    return userId.length > 8 ? userId.substring(0, 8) + '...' : userId;
  }

  Future<void> _markAsRead(String otherUserId) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?.id;
    if (userId != null) {
      await _communicationService.markConversationAsRead(userId, otherUserId);
      _loadConversations();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadConversations,
              child: _conversations.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(8.h),
                        child: Column(
                          children: [
                            Icon(
                              Icons.message_outlined,
                              size: 64.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              'No messages yet',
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
                      itemCount: _conversations.length,
                      itemBuilder: (context, index) {
                        final conv = _conversations[index];
                        final otherUserId = conv['other_user_id'] as String;
                        var user = _userCache[otherUserId];
                        
                        // If user not in cache, try loading it
                        if (user == null) {
                          debugPrint('User not in cache for $otherUserId, loading...');
                          _userService.getEmployeeById(otherUserId).then((loadedUser) {
                            if (mounted) {
                              if (loadedUser != null) {
                                debugPrint('Successfully loaded user: ${loadedUser.fullName ?? loadedUser.email}');
                                setState(() {
                                  _userCache[otherUserId] = loadedUser;
                                });
                              } else {
                                debugPrint('Failed to load user $otherUserId - user is null');
                                // Set a placeholder to avoid infinite loading
                                setState(() {
                                  _userCache[otherUserId] = UserModel(
                                    id: otherUserId,
                                    email: 'Unknown User',
                                    fullName: null,
                                    role: 'employee',
                                  );
                                });
                              }
                            }
                          }).catchError((e) {
                            debugPrint('Error loading user $otherUserId: $e');
                            // Set a placeholder on error
                            if (mounted) {
                              setState(() {
                                _userCache[otherUserId] = UserModel(
                                  id: otherUserId,
                                  email: 'Error Loading',
                                  fullName: null,
                                  role: 'employee',
                                );
                              });
                            }
                          });
                        }
                        
                        final unreadCount = conv['unread_count'] as int;
                        
                        return Card(
                          margin: EdgeInsets.only(bottom: 1.h),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundImage: user?.profilePhotoUrl != null
                                  ? NetworkImage(user!.profilePhotoUrl!)
                                  : null,
                              child: user?.profilePhotoUrl == null
                                  ? Icon(Icons.person)
                                  : null,
                            ),
                            title: Text(
                              _getDisplayName(user, otherUserId),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  conv['last_message'] ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 0.5.h),
                                Text(
                                  DateFormat('MMM dd, yyyy HH:mm').format(
                                    DateTime.parse(conv['last_message_time']),
                                  ),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Colors.grey[600],
                                      ),
                                ),
                              ],
                            ),
                            trailing: unreadCount > 0
                                ? Container(
                                    padding: EdgeInsets.all(1.w),
                                    decoration: const BoxDecoration(
                                      color: Colors.blue,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      unreadCount > 9 ? '9+' : unreadCount.toString(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  )
                                : null,
                            onTap: () async {
                              // Ensure user is loaded before navigating
                              UserModel? displayUser = _userCache[otherUserId];
                              if (displayUser == null) {
                                displayUser = await _userService.getEmployeeById(otherUserId);
                                if (displayUser != null) {
                                  _userCache[otherUserId] = displayUser;
                                  setState(() {});
                                }
                              }
                              
                              // If still null, use the conversation data or try one more time
                              if (displayUser == null) {
                                displayUser = await _userService.getEmployeeById(otherUserId);
                                if (displayUser != null) {
                                  _userCache[otherUserId] = displayUser;
                                }
                              }
                              
                              _markAsRead(otherUserId);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ConversationScreen(
                                    recipientId: otherUserId,
                                    recipientName: _getDisplayName(displayUser, otherUserId),
                                  ),
                                ),
                              ).then((_) => _loadConversations());
                            },
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ComposeMessageScreen(),
            ),
          ).then((_) => _loadConversations());
        },
        child: const Icon(Icons.edit_outlined),
      ),
    );
  }
}
