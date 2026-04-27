import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/task_model.dart';

class TaskService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<TaskModel>> getUserTasks(String userId) async {
    try {
      debugPrint('Fetching tasks for user: $userId');
      final response = await _supabase
          .from('tasks')
          .select()
          .or('assigned_to.eq.$userId,assigned_by.eq.$userId')
          .order('created_at', ascending: false);

      final tasks = (response as List)
          .map((json) => TaskModel.fromJson(json))
          .toList();
      
      debugPrint('Retrieved ${tasks.length} tasks from database');
      return tasks;
    } catch (e) {
      debugPrint('Error in getUserTasks: $e');
      rethrow;
    }
  }

  Future<TaskModel> createTask(TaskModel task) async {
    try {
      debugPrint('Inserting task: ${task.toJson()}');
      
      final response = await _supabase
          .from('tasks')
          .insert(task.toJson())
          .select();

      debugPrint('Insert response: $response');

      if (response == null || (response as List).isEmpty) {
        throw Exception('No data returned from insert');
      }

      return TaskModel.fromJson((response as List).first);
    } catch (e) {
      debugPrint('Error in createTask: $e');
      rethrow;
    }
  }

  Future<TaskModel> updateTask(TaskModel task) async {
    final response = await _supabase
        .from('tasks')
        .update(task.toJson())
        .eq('id', task.id)
        .select()
        .single();

    return TaskModel.fromJson(response);
  }

  Future<void> deleteTask(String taskId) async {
    try {
      debugPrint('Deleting task: $taskId');
      final response = await _supabase
          .from('tasks')
          .delete()
          .eq('id', taskId)
          .select();
      
      debugPrint('Delete response: $response');
      
      if (response == null || (response as List).isEmpty) {
        debugPrint('Warning: No rows deleted for task $taskId');
        throw Exception('Task not found or you do not have permission to delete it');
      }
      
      debugPrint('Task $taskId deleted successfully');
    } catch (e) {
      debugPrint('Error deleting task: $e');
      rethrow;
    }
  }

  Future<int> getActiveTasksCount(String userId) async {
    final response = await _supabase
        .from('tasks')
        .select('id')
        .eq('assigned_to', userId)
        .or('status.eq.pending,status.eq.in_progress');

    return (response as List).length;
  }

  Future<int> getUpcomingDeadlinesCount(String userId) async {
    final now = DateTime.now();
    final nextWeek = now.add(const Duration(days: 7));

    final response = await _supabase
        .from('tasks')
        .select('id')
        .eq('assigned_to', userId)
        .or('status.eq.pending,status.eq.in_progress')
        .gte('due_date', now.toIso8601String())
        .lte('due_date', nextWeek.toIso8601String());

    return (response as List).length;
  }

  /// Get active tasks count for a list of team member IDs
  Future<int> getTeamActiveTasksCount(List<String> teamMemberIds) async {
    if (teamMemberIds.isEmpty) return 0;

    final response = await _supabase
        .from('tasks')
        .select('id')
        .inFilter('assigned_to', teamMemberIds)
        .or('status.eq.pending,status.eq.in_progress');

    return (response as List).length;
  }

  /// Get upcoming deadlines count for a list of team member IDs
  Future<int> getTeamUpcomingDeadlinesCount(List<String> teamMemberIds) async {
    if (teamMemberIds.isEmpty) return 0;
    
    final now = DateTime.now();
    final nextWeek = now.add(const Duration(days: 7));
    
    final response = await _supabase
        .from('tasks')
        .select('id')
        .inFilter('assigned_to', teamMemberIds)
        .or('status.eq.pending,status.eq.in_progress')
        .gte('due_date', now.toIso8601String())
        .lte('due_date', nextWeek.toIso8601String());

    return (response as List).length;
  }
}
