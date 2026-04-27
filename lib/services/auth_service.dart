import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import 'approval_service.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ApprovalService _approvalService = ApprovalService();

  Future<UserModel> signIn(String email, String password) async {
    final response = await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );

    if (response.user == null) {
      throw Exception('Failed to sign in');
    }

    // Ensure session is established
    if (response.session == null) {
      throw Exception('Session not established. Please try again.');
    }

    // Wait a moment for session to be fully established
    await Future.delayed(const Duration(milliseconds: 100));

    // Get or create user profile
    UserModel? user = await getUserProfile(response.user!.id, throwOnError: true);
    if (user == null) {
      // Create employee record automatically
      try {
        user = await createEmployeeRecord(response.user!);
      } catch (e) {
        // If creation fails with "could not be retrieved" error, try fetching one more time
        if (e.toString().contains('could not be retrieved')) {
          debugPrint('Retrying to fetch user profile after creation error...');
          await Future.delayed(const Duration(milliseconds: 500));
          user = await getUserProfile(response.user!.id, throwOnError: true);
          if (user == null) {
            throw Exception(
              'Unable to access your employee record. '
              'Please contact your administrator for assistance.'
            );
          }
        } else {
          rethrow;
        }
      }
    }

    // Check if account is approved
    if (user.accountStatus != 'active') {
      if (user.accountStatus == 'pending_approval') {
        throw Exception('Your account is pending approval from your manager. Please wait for approval.');
      } else if (user.accountStatus == 'rejected') {
        throw Exception('Your account has been rejected. Please contact your manager.');
      } else if (user.accountStatus == 'suspended') {
        throw Exception('Your account has been suspended. Please contact your manager.');
      }
    }

    return user;
  }

  Future<UserModel> signUp(String email, String password, String fullName) async {
    final response = await _supabase.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
      // For mobile apps, you can use a deep link or disable email confirmation
      // emailRedirectTo: 'hrflowmobile://auth/callback',
    );

    if (response.user == null) {
      throw Exception('Failed to sign up');
    }

    // Check if email confirmation is required
    if (response.session == null) {
      // Email confirmation is required
      // The user will need to confirm their email before they can log in
      // For now, we'll still create the employee record
      // In production, you might want to handle this differently
    }

    // Create employee record automatically
    // Note: This might fail if RLS requires confirmed email
    // In that case, you'll need to disable email confirmation or handle it differently
    final user = await createEmployeeRecord(response.user!);
    return user;
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  Future<UserModel?> getCurrentUser() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    return await getUserProfile(user.id);
  }

  Future<UserModel?> getUserProfile(String userId, {bool throwOnError = false}) async {
    try {
      final response = await _supabase
          .from('employees')
          .select()
          .eq('id', userId)
          .single();

      return UserModel.fromJson(response);
    } on PostgrestException catch (e) {
      // PGRST116 means no rows returned (record doesn't exist)
      if (e.code == 'PGRST116') {
        debugPrint('Employee record not found for user $userId');
        return null;
      }
      // Other PostgrestExceptions (like RLS violations) should be logged
      debugPrint('Error fetching user profile: ${e.message} (code: ${e.code})');
      if (throwOnError) rethrow;
      return null;
    } catch (e) {
      debugPrint('Unexpected error fetching user profile: $e');
      if (throwOnError) rethrow;
      return null;
    }
  }

  Future<UserModel> createEmployeeRecord(User user, {bool requiresApproval = true}) async {
    // First, check if the record already exists
    UserModel? existingUser;
    try {
      existingUser = await getUserProfile(user.id);
      if (existingUser != null) {
        debugPrint('Employee record already exists for user ${user.id}');
        return existingUser;
      }
    } catch (e) {
      debugPrint('Error checking existing user: $e');
      // Continue to create if check fails
    }

    final userData = {
      'id': user.id,
      'email': user.email ?? '',
      'full_name': user.userMetadata?['full_name'] ?? '',
      'role': 'employee',
      'account_status': requiresApproval ? 'pending_approval' : 'active',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    try {
      // Try insert first
      final response = await _supabase
          .from('employees')
          .insert(userData)
          .select()
          .single();

      final fetchedUser = UserModel.fromJson(response);

      // Send approval notification for new records
      if (requiresApproval) {
        try {
          await _approvalService.sendApprovalNotification(
            employeeId: user.id,
            employeeEmail: user.email ?? '',
            employeeName: user.userMetadata?['full_name'] ?? 'New Employee',
          );
        } catch (e) {
          debugPrint('Error sending approval notification: $e');
          // Don't fail the signup if notification fails
        }
      }

      return fetchedUser;
    } on PostgrestException catch (e) {
      // Handle duplicate key error - record already exists
      if (e.code == '23505') {
        debugPrint('Duplicate key error: Employee record already exists for user ${user.id}');
        // Retry fetching with exponential backoff
        for (int i = 0; i < 3; i++) {
          existingUser = await getUserProfile(user.id);
          if (existingUser != null) {
            debugPrint('Successfully retrieved existing employee record');
            return existingUser;
          }
          debugPrint('Retry ${i + 1}/3: Could not fetch employee record, retrying...');
          await Future.delayed(Duration(milliseconds: 200 * (i + 1)));
        }
        // If we still can't fetch it after retries, throw a more helpful error
        throw Exception(
          'Employee record exists but could not be retrieved. '
          'This may be due to Row Level Security policies. '
          'Please contact support if this issue persists.'
        );
      }
      // Re-throw other PostgrestExceptions
      rethrow;
    }
  }

  Future<void> updateUser(UserModel user) async {
    try {
      // Only update fields that users are allowed to edit
      final updateData = {
        'full_name': user.fullName,
        'phone': user.phone,
        'profile_photo_url': user.profilePhotoUrl,
        'emergency_contact': user.emergencyContact,
        'emergency_phone': user.emergencyPhone,
        'address': user.address,
        'updated_at': DateTime.now().toIso8601String(),
      };
      
      debugPrint('Updating user profile: ${user.id}');
      debugPrint('Update data: $updateData');
      
      final response = await _supabase
          .from('employees')
          .update(updateData)
          .eq('id', user.id)
          .select()
          .single();
      
      debugPrint('Profile update successful: $response');
    } catch (e) {
      debugPrint('Error updating user profile: $e');
      rethrow;
    }
  }

  User? get currentAuthUser => _supabase.auth.currentUser;
}
