import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/communication_service.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';

class ConversationScreen extends StatefulWidget {
  final String recipientId;
  final String recipientName;

  const ConversationScreen({
    super.key,
    required this.recipientId,
    required this.recipientName,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final CommunicationService _communicationService = CommunicationService();
  final UserService _userService = UserService();
  final ScrollController _scrollController = ScrollController();
  
  List<Map<String, dynamic>> _messages = [];
  UserModel? _recipient;
  UserModel? _currentUser;
  bool _isLoading = true;
  bool _isSending = false;
  final TextEditingController _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadConversation();
  }

  Future<void> _loadConversation() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      
      if (userId == null) return;

      // Load current user
      _currentUser = authProvider.currentUser;
      
      // Load recipient
      _recipient = await _userService.getEmployeeById(widget.recipientId);
      
      // Load messages for this conversation
      try {
        final allMessages = await _communicationService.getMessages(userId);
        debugPrint('Loaded ${allMessages.length} total messages');
        
        // Filter messages for this conversation
        _messages = allMessages.where((msg) {
          final senderId = msg['sender_id'] as String?;
          final receiverId = msg['receiver_id'] as String?;
          return (senderId == userId && receiverId == widget.recipientId) ||
                 (senderId == widget.recipientId && receiverId == userId);
        }).toList();
        
        debugPrint('Filtered to ${_messages.length} messages for conversation with ${widget.recipientId}');
        
        // Sort by created_at ascending (oldest first)
        _messages.sort((a, b) => DateTime.parse(a['created_at'] as String)
            .compareTo(DateTime.parse(b['created_at'] as String)));
      } catch (e) {
        debugPrint('Error loading messages: $e');
        _messages = [];
      }
      
      // Mark messages as read
      await _communicationService.markConversationAsRead(userId, widget.recipientId);
      if (!mounted) return;
      
      // Scroll to bottom
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    } catch (e) {
      debugPrint('Error loading conversation: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    setState(() => _isSending = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      
      if (userId == null) return;

      await _communicationService.sendMessage(
        senderId: userId,
        receiverId: widget.recipientId,
        content: _messageController.text.trim(),
      );

      _messageController.clear();
      if (!mounted) return;
      await _loadConversation();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending message: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.recipientName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_recipient?.email != null)
              Text(
                _recipient!.email!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: _messages.isEmpty
                      ? Center(
                          child: Text(
                            'No messages yet',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Colors.grey[600],
                                ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.all(4.w),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final message = _messages[index];
                            final isSent = message['sender_id'] == userId;
                            
                            return Align(
                              alignment: isSent ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                margin: EdgeInsets.only(bottom: 1.h),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 4.w,
                                  vertical: 1.5.h,
                                ),
                                constraints: BoxConstraints(
                                  maxWidth: MediaQuery.of(context).size.width * 0.75,
                                ),
                                decoration: BoxDecoration(
                                  color: isSent
                                      ? Theme.of(context).primaryColor
                                      : Colors.grey[300],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      message['content'] ?? '',
                                      style: TextStyle(
                                        color: isSent ? Colors.white : Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: 0.5.h),
                                    Text(
                                      DateFormat('HH:mm').format(
                                        DateTime.parse(message['created_at']),
                                      ),
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        color: isSent
                                            ? Colors.white70
                                            : Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Container(
                  padding: EdgeInsets.all(2.w),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.2),
                        spreadRadius: 1,
                        blurRadius: 5,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: const InputDecoration(
                            hintText: 'Type a message...',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                          maxLines: null,
                          textCapitalization: TextCapitalization.sentences,
                        ),
                      ),
                      SizedBox(width: 2.w),
                      IconButton(
                        onPressed: _isSending ? null : _sendMessage,
                        icon: _isSending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.send),
                        color: Theme.of(context).primaryColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }
}
