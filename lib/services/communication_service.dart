import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommunicationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getMessages(String userId) async {
    try {
      final response = await _supabase
          .from('messages')
          .select()
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .order('created_at', ascending: false);

      debugPrint('Loaded ${(response as List).length} messages for user $userId');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error loading messages: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getConversations(String userId) async {
    // Get unique conversation partners
    final messages = await getMessages(userId);
    final conversationMap = <String, Map<String, dynamic>>{};

    for (var message in messages) {
      final otherUserId = message['sender_id'] == userId
          ? message['receiver_id']
          : message['sender_id'];
      
      if (!conversationMap.containsKey(otherUserId)) {
        conversationMap[otherUserId] = {
          'other_user_id': otherUserId,
          'last_message': message['content'],
          'last_message_time': message['created_at'],
          'is_read': message['is_read'],
          'unread_count': 0,
        };
      } else {
        final conv = conversationMap[otherUserId]!;
        final messageTime = DateTime.parse(message['created_at']);
        final lastTime = DateTime.parse(conv['last_message_time']);
        
        if (messageTime.isAfter(lastTime)) {
          conv['last_message'] = message['content'];
          conv['last_message_time'] = message['created_at'];
          conv['is_read'] = message['is_read'];
        }
        
        if (message['receiver_id'] == userId && message['is_read'] == false) {
          conv['unread_count'] = (conv['unread_count'] as int) + 1;
        }
      }
    }

    return conversationMap.values.toList()
      ..sort((a, b) => DateTime.parse(b['last_message_time'])
          .compareTo(DateTime.parse(a['last_message_time'])));
  }

  Future<List<Map<String, dynamic>>> getAnnouncements() async {
    final response = await _supabase
        .from('announcements')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<int> getUnreadMessagesCount(String userId) async {
    final response = await _supabase
        .from('messages')
        .select('id')
        .eq('receiver_id', userId)
        .eq('is_read', false);

    return (response as List).length;
  }

  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String content,
  }) async {
    await _supabase.from('messages').insert({
      'sender_id': senderId,
      'receiver_id': receiverId,
      'content': content,
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> markAsRead(String messageId) async {
    await _supabase
        .from('messages')
        .update({'is_read': true})
        .eq('id', messageId);
  }

  Future<void> markConversationAsRead(String userId, String otherUserId) async {
    await _supabase
        .from('messages')
        .update({'is_read': true})
        .eq('receiver_id', userId)
        .eq('sender_id', otherUserId)
        .eq('is_read', false);
  }

  Future<void> createAnnouncement({
    required String createdBy,
    required String title,
    required String content,
  }) async {
    await _supabase.from('announcements').insert({
      'created_by': createdBy,
      'title': title,
      'content': content,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Get messages for a manager's team
  Future<List<Map<String, dynamic>>> getTeamMessages(String managerId) async {
    // Get team member IDs
    final teamMembers = await _supabase
        .from('employees')
        .select('id')
        .eq('manager_id', managerId);

    if (teamMembers.isEmpty || (teamMembers as List).isEmpty) return [];

    final teamMemberIds = (teamMembers as List)
        .map((e) => e['id'] as String)
        .toList();

    if (teamMemberIds.isEmpty) return [];

    // Build OR query for messages involving team members
    final senderConditions = teamMemberIds.map((id) => 'sender_id.eq.$id').join(',');
    final receiverConditions = teamMemberIds.map((id) => 'receiver_id.eq.$id').join(',');
    final allConditions = '$senderConditions,$receiverConditions';

    final response = await _supabase
        .from('messages')
        .select()
        .or(allConditions)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Send announcement to entire team
  Future<void> sendTeamAnnouncement({
    required String managerId,
    required String senderId,
    required String content,
  }) async {
    // Get team member IDs
    final teamMembers = await _supabase
        .from('employees')
        .select('id')
        .eq('manager_id', managerId);

    if (teamMembers.isEmpty || (teamMembers as List).isEmpty) return;

    final teamMemberIds = (teamMembers as List)
        .map((e) => e['id'] as String)
        .toList();

    // Send message to each team member
    final messages = teamMemberIds.map((receiverId) => {
      'sender_id': senderId,
      'receiver_id': receiverId,
      'content': content,
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    }).toList();

    await _supabase.from('messages').insert(messages);
  }
}
