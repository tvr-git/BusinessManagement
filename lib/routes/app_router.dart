import 'package:go_router/go_router.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/waiting_for_approval_screen.dart';
import '../screens/main/main_navigation.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/leave/leave_list_screen.dart';
import '../screens/tasks/task_list_screen.dart';
import '../screens/communication/communication_screen.dart';
import '../screens/admin/admin_screen.dart';
import '../screens/profile/profile_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/login',
    // No redirect - navigation will be handled manually after login
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/waiting-approval',
        builder: (context, state) => const WaitingForApprovalScreen(),
      ),
      GoRoute(
        path: '/main',
        builder: (context, state) => const MainNavigation(),
        routes: [
          GoRoute(
            path: 'dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: 'leave',
            builder: (context, state) => const LeaveListScreen(),
          ),
          GoRoute(
            path: 'tasks',
            builder: (context, state) => const TaskListScreen(),
          ),
          GoRoute(
            path: 'communication',
            builder: (context, state) => const CommunicationScreen(),
          ),
          GoRoute(
            path: 'admin',
            builder: (context, state) => const AdminScreen(),
          ),
          GoRoute(
            path: 'profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );
}
