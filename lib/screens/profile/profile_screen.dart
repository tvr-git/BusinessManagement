import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/company_branding.dart';
import 'profile_edit_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    debugPrint('ProfileScreen: Building with user: ${user?.email ?? "null"}');
    debugPrint('ProfileScreen: User role: ${user?.role ?? "null"}');
    debugPrint('ProfileScreen: Account status: ${user?.accountStatus ?? "null"}');

    // If user is null, show error message
    if (user == null) {
      debugPrint('ProfileScreen: User is null, showing error screen');
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profile'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64.sp,
                color: Colors.red,
              ),
              SizedBox(height: 2.h),
              Text(
                'Unable to load profile',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              SizedBox(height: 1.h),
              Text(
                'Please try logging out and logging back in',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
              SizedBox(height: 2.h),
              ElevatedButton(
                onPressed: () async {
                  await authProvider.signOut();
                  if (context.mounted) {
                    context.go('/login');
                  }
                },
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile Header
            Container(
              padding: EdgeInsets.all(6.w),
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40.sp,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    backgroundImage: user.profilePhotoUrl != null
                        ? NetworkImage(user.profilePhotoUrl!)
                        : null,
                    child: user.profilePhotoUrl == null
                        ? Icon(
                            Icons.person,
                            size: 40.sp,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    user.fullName ?? 'User',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  SizedBox(height: 0.5.h),
                  Text(
                    user.email,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                  SizedBox(height: 1.h),
                  Image.asset(
                    CompanyBranding.logoForCompany(user.company),
                    height: 5.h,
                    fit: BoxFit.contain,
                  ),
                  SizedBox(height: 1.h),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      user.role.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Profile Information
            Padding(
              padding: EdgeInsets.all(4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Personal Information',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ProfileEditScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit'),
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  _buildOptionalInfoRow(context, Icons.business_outlined, 'Company', user.company),
                  _buildOptionalInfoRow(context, Icons.phone_outlined, 'Phone', user.phone),
                  _buildOptionalInfoRow(context, Icons.business_center_outlined, 'Department', user.department),
                  _buildOptionalInfoRow(context, Icons.work_outline, 'Designation', user.designation),
                  _buildOptionalInfoRow(context, Icons.email_outlined, 'Personal Email', user.personalEmail),
                  _buildOptionalInfoRow(context, Icons.badge_outlined, 'PAN Number', user.panNumber),
                  _buildOptionalInfoRow(context, Icons.credit_card_outlined, 'Aadhar Number', user.aadharNumber),
                  _buildOptionalInfoRow(context, Icons.groups_outlined, 'Reporting Manager', user.reportingManager),
                  _buildOptionalInfoRow(context, Icons.apartment_outlined, 'Association Type', user.associationType),
                  _buildOptionalInfoRow(context, Icons.location_on_outlined, 'Address', user.address),
                  _buildOptionalInfoRow(context, Icons.person_outline, 'Emergency Contact', user.emergencyContact),
                  _buildOptionalInfoRow(context, Icons.phone_outlined, 'Emergency Phone', user.emergencyPhone),
                  if (user.joiningDate != null)
                    _buildOptionalInfoRow(
                      context,
                      Icons.event_available_outlined,
                      'Joining Date',
                      _formatDate(user.joiningDate!),
                    ),
                  if (user.dateOfBirth != null)
                    _buildOptionalInfoRow(
                      context,
                      Icons.cake_outlined,
                      'Date of Birth',
                      _formatDate(user.dateOfBirth!),
                    ),
                  SizedBox(height: 2.h),
                  // Documents Section
                  Text(
                    'Documents',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SizedBox(height: 2.h),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: const Text('Certificates'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        // Navigate to documents
                      },
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.school_outlined),
                      title: const Text('Training Records'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        // Navigate to training records
                      },
                    ),
                  ),
                  SizedBox(height: 4.h),
                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await authProvider.signOut();
                        if (context.mounted) {
                          context.go('/login');
                        }
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign Out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        padding: EdgeInsets.symmetric(vertical: 2.h),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionalInfoRow(
    BuildContext context,
    IconData icon,
    String label,
    String? value,
  ) {
    if (value == null || value.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        Icon(icon, color: Colors.grey[600], size: 20.sp),
        SizedBox(width: 3.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
              SizedBox(height: 0.5.h),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();
    return '$d/$m/$y';
  }
}
