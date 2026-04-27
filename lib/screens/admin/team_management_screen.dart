import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_model.dart';
import '../../services/team_service.dart';
import '../../services/user_service.dart';

class TeamManagementScreen extends StatefulWidget {
  const TeamManagementScreen({super.key});

  @override
  State<TeamManagementScreen> createState() => _TeamManagementScreenState();
}

class _TeamManagementScreenState extends State<TeamManagementScreen> {
  final TeamService _teamService = TeamService();
  final UserService _userService = UserService();
  
  List<UserModel> _managers = [];
  List<UserModel> _unassignedEmployees = [];
  Map<String, List<UserModel>> _teams = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final managers = await _teamService.getManagers();
      final unassigned = await _teamService.getUnassignedEmployees();
      final teams = await _teamService.getAllTeams();

      setState(() {
        _managers = managers;
        _unassignedEmployees = unassigned;
        _teams = teams;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading team data: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _assignEmployeeToManager(UserModel employee, UserModel? manager) async {
    try {
      await _teamService.assignEmployeeToManager(
        employee.id,
        manager?.id,
        teamName: manager?.teamName ?? manager?.fullName ?? 'Unassigned',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              manager != null
                  ? '${employee.fullName} assigned to ${manager.fullName}'
                  : '${employee.fullName} unassigned',
            ),
            backgroundColor: Colors.green,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  void _showAssignDialog(UserModel employee) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Assign ${employee.fullName}'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _managers.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return ListTile(
                  title: const Text('Unassigned'),
                  leading: const Icon(Icons.person_off),
                  onTap: () {
                    Navigator.pop(context);
                    _assignEmployeeToManager(employee, null);
                  },
                );
              }
              final manager = _managers[index - 1];
              return ListTile(
                title: Text(manager.fullName ?? manager.email),
                subtitle: Text(manager.role.toUpperCase()),
                leading: CircleAvatar(
                  child: Text((manager.fullName ?? 'M')[0].toUpperCase()),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _assignEmployeeToManager(employee, manager);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Management'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(4.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Unassigned Employees
                    if (_unassignedEmployees.isNotEmpty) ...[
                      Text(
                        'Unassigned Employees',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      SizedBox(height: 2.h),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _unassignedEmployees.length,
                        itemBuilder: (context, index) {
                          final employee = _unassignedEmployees[index];
                          return Card(
                            margin: EdgeInsets.only(bottom: 1.h),
                            child: ListTile(
                              title: Text(employee.fullName ?? employee.email),
                              subtitle: Text(employee.department ?? 'No department'),
                              trailing: IconButton(
                                icon: const Icon(Icons.arrow_forward),
                                onPressed: () => _showAssignDialog(employee),
                              ),
                            ),
                          );
                        },
                      ),
                      SizedBox(height: 4.h),
                    ],
                    // Teams
                    Text(
                      'Teams',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    SizedBox(height: 2.h),
                    if (_teams.isEmpty)
                      Padding(
                        padding: EdgeInsets.all(8.h),
                        child: Center(
                          child: Text(
                            'No teams assigned yet',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Colors.grey[600],
                                ),
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _teams.length,
                        itemBuilder: (context, index) {
                          final managerId = _teams.keys.elementAt(index);
                          final manager = _managers.firstWhere(
                            (m) => m.id == managerId,
                            orElse: () => _managers.first,
                          );
                          final teamMembers = _teams[managerId] ?? [];

                          return Card(
                            margin: EdgeInsets.only(bottom: 2.h),
                            child: ExpansionTile(
                              leading: CircleAvatar(
                                child: Text((manager.fullName ?? 'M')[0].toUpperCase()),
                              ),
                              title: Text(manager.fullName ?? manager.email),
                              subtitle: Text('${teamMembers.length} team members'),
                              children: [
                                if (teamMembers.isEmpty)
                                  Padding(
                                    padding: EdgeInsets.all(4.w),
                                    child: Text(
                                      'No team members',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: Colors.grey[600],
                                          ),
                                    ),
                                  )
                                else
                                  ...teamMembers.map((member) => ListTile(
                                        leading: const Icon(Icons.person_outline),
                                        title: Text(member.fullName ?? member.email),
                                        subtitle: Text(member.designation ?? 'Employee'),
                                        trailing: IconButton(
                                          icon: const Icon(Icons.edit),
                                          onPressed: () => _showAssignDialog(member),
                                        ),
                                      )),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
