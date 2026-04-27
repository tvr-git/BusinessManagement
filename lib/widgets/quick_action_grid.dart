import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sizer/sizer.dart';
import '../../screens/leave/leave_request_screen.dart';
import '../../screens/tasks/task_create_screen.dart';
import '../../screens/communication/messages_screen.dart';
import '../../screens/petty_cash/petty_cash_request_screen.dart';
import '../../screens/travel/travel_request_screen.dart';
import '../../screens/assets/asset_request_screen.dart';

class QuickActionGrid extends StatelessWidget {
  const QuickActionGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickAction(
        icon: Icons.add_circle_outline,
        label: 'Request Leave',
        color: Colors.blue,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LeaveRequestScreen()),
          );
        },
      ),
      _QuickAction(
        icon: Icons.add_task_outlined,
        label: 'New Task',
        color: Colors.green,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TaskCreateScreen()),
          );
        },
      ),
      _QuickAction(
        icon: Icons.message_outlined,
        label: 'Send Message',
        color: Colors.orange,
        onTap: () {
          context.go('/main/communication');
        },
      ),
      _QuickAction(
        icon: Icons.account_balance_wallet_outlined,
        label: 'Petty Cash',
        color: Colors.purple,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const PettyCashRequestScreen(),
            ),
          );
        },
      ),
      _QuickAction(
        icon: Icons.flight_outlined,
        label: 'Travel Request',
        color: Colors.teal,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TravelRequestScreen(),
            ),
          );
        },
      ),
      _QuickAction(
        icon: Icons.inventory_outlined,
        label: 'Asset Request',
        color: Colors.indigo,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AssetRequestScreen(),
            ),
          );
        },
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2.w,
        mainAxisSpacing: 2.h,
        childAspectRatio: 0.9,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        final action = actions[index];
        return InkWell(
          onTap: action.onTap,
          borderRadius: BorderRadius.circular(12),
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(3.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    action.icon,
                    size: 32.sp,
                    color: action.color,
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    action.label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10.sp,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _QuickAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}
