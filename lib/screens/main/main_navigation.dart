import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../dashboard/dashboard_screen.dart';
import '../leave/leave_list_screen.dart';
import '../tasks/task_list_screen.dart';
import '../communication/communication_screen.dart';
import '../admin/admin_screen.dart';
import '../profile/profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const LeaveListScreen(),
    const TaskListScreen(),
    const CommunicationScreen(),
    const AdminScreen(),
    const ProfileScreen(),
  ];

  final List<NavigationDestination> _destinations = [
    const NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: 'Dashboard',
    ),
    const NavigationDestination(
      icon: Icon(Icons.calendar_today_outlined),
      selectedIcon: Icon(Icons.calendar_today),
      label: 'Leave',
    ),
    const NavigationDestination(
      icon: Icon(Icons.task_outlined),
      selectedIcon: Icon(Icons.task),
      label: 'Tasks',
    ),
    const NavigationDestination(
      icon: Icon(Icons.message_outlined),
      selectedIcon: Icon(Icons.message),
      label: 'Messages',
    ),
    const NavigationDestination(
      icon: Icon(Icons.admin_panel_settings_outlined),
      selectedIcon: Icon(Icons.admin_panel_settings),
      label: 'Admin',
    ),
    const NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    
    // Show admin tab only if user is admin or manager
    final showAdminTab = authProvider.currentUser?.role == 'admin' ||
        authProvider.currentUser?.role == 'manager';

    final filteredDestinations = showAdminTab
        ? _destinations
        : _destinations.where((d) => d.label != 'Admin').toList();

    final filteredScreens = showAdminTab
        ? _screens
        : _screens.where((s) => s is! AdminScreen).toList();

    // Calculate the display index for the navigation bar
    // _currentIndex stores the actual screen index in the full _screens list
    // adjustedIndex is the index in the filtered list (what the nav bar shows)
    int adjustedIndex = _currentIndex;
    
    if (!showAdminTab) {
      // Employee: map full screen index to filtered index
      // Full screens: [Dashboard(0), Leave(1), Tasks(2), Messages(3), Admin(4), Profile(5)]
      // Filtered screens: [Dashboard(0), Leave(1), Tasks(2), Messages(3), Profile(4)]
      if (_currentIndex == 5) {
        adjustedIndex = 4; // Profile (screen 5 → filtered 4)
      } else if (_currentIndex == 4) {
        adjustedIndex = 3; // Admin doesn't exist for employees, fallback to Messages
        _currentIndex = 3; // Also update _currentIndex to prevent getting stuck
      }
      // else _currentIndex 0-3 maps directly to filtered 0-3
    }
    
    // Ensure index is valid for filtered screens
    if (adjustedIndex >= filteredScreens.length) {
      adjustedIndex = filteredScreens.length - 1;
      _currentIndex = showAdminTab ? adjustedIndex : (adjustedIndex >= 4 ? adjustedIndex + 1 : adjustedIndex);
    }
    if (adjustedIndex < 0) {
      adjustedIndex = 0;
      _currentIndex = 0;
    }

    return Scaffold(
      body: IndexedStack(
        // Use adjustedIndex for filtered screens
        index: adjustedIndex,
        children: filteredScreens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: adjustedIndex < filteredDestinations.length ? adjustedIndex : 0,
        onTap: (index) {
          setState(() {
            // Map filtered index to actual screen index
            if (showAdminTab) {
              // Manager/Admin: direct mapping
              _currentIndex = index;
            } else {
              // Employee: skip Admin tab (index 4)
              // Filtered indices: 0=Dashboard, 1=Leave, 2=Tasks, 3=Messages, 4=Profile
              // Actual indices: 0=Dashboard, 1=Leave, 2=Tasks, 3=Messages, 4=Admin, 5=Profile
              _currentIndex = index >= 4 ? index + 1 : index;
            }
          });
        },
        type: BottomNavigationBarType.fixed, // Fixed type prevents shifting and looks better with 5-6 items
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        selectedFontSize: 12,
        unselectedFontSize: 11,
        items: filteredDestinations.asMap().entries.map((entry) {
          final index = entry.key;
          final dest = entry.value;
          
          // Extract icon data from NavigationDestination
          IconData icon;
          IconData selectedIcon;
          
          if (dest.icon is Icon) {
            icon = (dest.icon as Icon).icon!;
          } else {
            icon = Icons.circle;
          }
          
          if (dest.selectedIcon is Icon) {
            selectedIcon = (dest.selectedIcon as Icon).icon!;
          } else {
            selectedIcon = icon;
          }
          
          String label = dest.label;
          
          // Shorten labels for better fit when admin tab is shown
          if (showAdminTab) {
            if (label == 'Dashboard') label = 'Home';
            if (label == 'Messages') label = 'Msgs';
          }
          
          return BottomNavigationBarItem(
            icon: Icon(icon),
            activeIcon: Icon(selectedIcon),
            label: label,
          );
        }).toList(),
      ),
    );
  }
}
