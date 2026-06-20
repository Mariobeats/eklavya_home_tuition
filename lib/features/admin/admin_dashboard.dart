import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../models/lead_model.dart';
import '../../models/parent_model.dart';
import '../../models/teacher_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../providers/profile_provider.dart';
import 'widgets/parent_management_view.dart';
import 'widgets/teacher_management_view.dart';
import 'lead_list_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final displayName = authProvider.userModel?.displayName ?? 'Admin';
    
    // Bottom navigation pages
    final List<Widget> pages = [
      _buildHomeTab(context, displayName),
      const LeadListScreen(),
      const TeacherManagementView(),
      const ParentManagementView(),
      _buildProfileTab(context, authProvider),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.admin_panel_settings_rounded, color: AppColors.primaryBlue, size: 26),
            const SizedBox(width: 8),
            Text(
              'EKLAVYA ADMIN',
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.bold,
                fontSize: 18,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        elevation: 0,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Leads',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Teachers',
          ),
          NavigationDestination(
            icon: Icon(Icons.supervisor_account_outlined),
            selectedIcon: Icon(Icons.supervisor_account_rounded),
            label: 'Parents',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // Home Tab containing metrics and quick actions
  Widget _buildHomeTab(BuildContext context, String displayName) {
    final theme = Theme.of(context);
    final leadProvider = context.read<LeadProvider>();
    final profileProvider = context.read<ProfileProvider>();

    return StreamBuilder<List<ParentModel>>(
      stream: profileProvider.allParentsStream,
      builder: (context, parentSnapshot) {
        return StreamBuilder<List<TeacherModel>>(
          stream: profileProvider.allTeachersStream,
          builder: (context, teacherSnapshot) {
            return StreamBuilder<List<LeadModel>>(
              stream: leadProvider.allLeadsStream,
              builder: (context, leadSnapshot) {
                final parentsCount = parentSnapshot.data?.length ?? 0;
                final teachersCount = teacherSnapshot.data?.length ?? 0;
                final leads = leadSnapshot.data ?? [];
                
                final totalLeads = leads.length;
                
                // Today's Leads count
                final now = DateTime.now();
                final todayLeadsCount = leads.where((l) {
                  final created = l.createdAt;
                  return created.day == now.day && 
                         created.month == now.month && 
                         created.year == now.year;
                }).length;
                
                // Active Leads count (not converted and not closed)
                final activeLeadsCount = leads.where((l) => 
                  l.status != LeadStatus.converted && 
                  l.status != LeadStatus.closed
                ).length;
                
                // Converted Leads count
                final convertedLeadsCount = leads.where((l) => 
                  l.status == LeadStatus.converted
                ).length;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Welcome Header
                      Text(
                        'Control Panel,',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        displayName,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Metrics Title
                      Row(
                        children: [
                          const Icon(Icons.bar_chart_rounded, color: AppColors.primaryBlue, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Real-time Metrics',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Grid of Metric Cards
                      GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 1.25,
                        children: [
                          _buildMetricCard(
                            title: 'Total Parents',
                            value: '$parentsCount',
                            icon: Icons.supervisor_account_rounded,
                            color: Colors.blue,
                          ),
                          _buildMetricCard(
                            title: 'Total Teachers',
                            value: '$teachersCount',
                            icon: Icons.people_rounded,
                            color: Colors.green,
                          ),
                          _buildMetricCard(
                            title: 'Total Leads',
                            value: '$totalLeads',
                            icon: Icons.receipt_long_rounded,
                            color: Colors.indigo,
                          ),
                          _buildMetricCard(
                            title: 'Today\'s Leads',
                            value: '$todayLeadsCount',
                            icon: Icons.today_rounded,
                            color: Colors.orange,
                          ),
                          _buildMetricCard(
                            title: 'Active Leads',
                            value: '$activeLeadsCount',
                            icon: Icons.pending_actions_rounded,
                            color: Colors.deepOrange,
                          ),
                          _buildMetricCard(
                            title: 'Converted Leads',
                            value: '$convertedLeadsCount',
                            icon: Icons.check_circle_rounded,
                            color: Colors.teal,
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // Quick Actions Section
                      Row(
                        children: [
                          const Icon(Icons.flash_on_rounded, color: AppColors.warning, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Quick Actions',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Actions Grid
                      GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 1.4,
                        children: [
                          _buildActionCard(
                            title: 'Manage Leads',
                            subtitle: 'Filter & Assign',
                            icon: Icons.receipt_long_rounded,
                            color: AppColors.primaryBlue,
                            onTap: () {
                              setState(() {
                                _currentIndex = 1;
                              });
                            },
                          ),
                          _buildActionCard(
                            title: 'Manage Teachers',
                            subtitle: 'Verify & Search',
                            icon: Icons.people_rounded,
                            color: AppColors.success,
                            onTap: () {
                              setState(() {
                                _currentIndex = 2;
                              });
                            },
                          ),
                          _buildActionCard(
                            title: 'Manage Parents',
                            subtitle: 'View Profiles',
                            icon: Icons.supervisor_account_rounded,
                            color: AppColors.accentBlue,
                            onTap: () {
                              setState(() {
                                _currentIndex = 3;
                              });
                            },
                          ),
                          _buildActionCard(
                            title: 'Manage Areas',
                            subtitle: 'Indore Master List',
                            icon: Icons.map_rounded,
                            color: AppColors.warning,
                            onTap: () {
                              _showAreaManagementDialog(context);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                );
              }
            );
          }
        );
      }
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Profile Tab (Admin details, About App, integrated settings & logout)
  Widget _buildProfileTab(BuildContext context, AuthProvider authProvider) {
    final theme = Theme.of(context);
    final email = FirebaseAuth.instance.currentUser?.email ?? 'admin@eklavya.com';

    return ListView(
      padding: const EdgeInsets.all(24.0),
      children: [
        // Profile Card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.primaryBlue.withAlpha(20),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    size: 44,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  authProvider.userModel?.displayName ?? 'Admin User',
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withAlpha(30),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'System Administrator',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.email_outlined, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Text(
                      email,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Settings Section (Moved inside Profile)
        Text(
          'Integrated Settings',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.map_rounded, color: AppColors.primaryBlue),
                title: const Text('Manage Areas'),
                subtitle: const Text('Add or remove master Indore areas'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                onTap: () => _showAreaManagementDialog(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded, color: AppColors.primaryBlue),
                title: const Text('About Eklavya App'),
                subtitle: const Text('Commercial MVP - Platform Rules'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                onTap: () {
                  _showAboutDialog(context);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // App Info Section
        Card(
          color: AppColors.border.withAlpha(50),
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Text(
                  'Eklavya Home Tuition Platform',
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Version: 1.0.0 (Phase 5A Build)',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),

        // Logout
        CustomButton(
          text: 'Sign Out Administrator',
          isOutlined: true,
          icon: Icons.logout_rounded,
          onPressed: () async {
            await authProvider.signOut();
            if (context.mounted) {
              context.go('/welcome');
            }
          },
        ),
      ],
    );
  }

  // Area Management Dialog
  void _showAreaManagementDialog(BuildContext context) {
    final profileProvider = context.read<ProfileProvider>();
    profileProvider.fetchAreas(); // refresh

    final TextEditingController areaController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Consumer<ProfileProvider>(
              builder: (context, provider, child) {
                return AlertDialog(
                  title: Row(
                    children: [
                      const Icon(Icons.map_rounded, color: AppColors.primaryBlue),
                      const SizedBox(width: 8),
                      Text(
                        'Manage Areas',
                        style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Form to add a new area
                        Form(
                          key: formKey,
                          child: Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: areaController,
                                  decoration: const InputDecoration(
                                    hintText: 'Enter new area name',
                                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Cannot be empty';
                                    }
                                    if (provider.areas.any((a) => a.toLowerCase() == value.trim().toLowerCase())) {
                                      return 'Already exists';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                icon: provider.isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.add_rounded),
                                onPressed: provider.isLoading
                                    ? null
                                    : () async {
                                        if (formKey.currentState!.validate()) {
                                          final success = await provider.addArea(areaController.text.trim());
                                          if (success) {
                                            areaController.clear();
                                            setDialogState(() {});
                                          }
                                        }
                                      },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 8),
                        
                        // List of areas
                        Expanded(
                          child: provider.areas.isEmpty
                              ? const Center(
                                  child: Text('No areas configured', style: TextStyle(color: AppColors.textSecondary)),
                                )
                              : ListView.builder(
                                  itemCount: provider.areas.length,
                                  itemBuilder: (context, index) {
                                    final area = provider.areas[index];
                                    return ListTile(
                                      title: Text(area),
                                      contentPadding: EdgeInsets.zero,
                                      trailing: IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                                        onPressed: provider.isLoading
                                            ? null
                                            : () async {
                                                final confirm = await showDialog<bool>(
                                                  context: context,
                                                  builder: (context) => AlertDialog(
                                                    title: const Text('Delete Area?'),
                                                    content: Text('Are you sure you want to remove "$area"?'),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () => Navigator.pop(context, false),
                                                        child: const Text('Cancel'),
                                                      ),
                                                      TextButton(
                                                        onPressed: () => Navigator.pop(context, true),
                                                        child: const Text('Delete', style: TextStyle(color: AppColors.error)),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (confirm == true) {
                                                  await provider.deleteArea(area);
                                                  setDialogState(() {});
                                                }
                                              },
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Done'),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  // About Eklavya Dialog
  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            'About Eklavya Platform',
            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Eklavya Home Tuition is a private lead management solution.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                '• Parents and teachers never see each other\'s contact details.\n'
                '• Only authenticated system administrators can access address/phone info.\n'
                '• All introductions and assignments must go through approved channels.',
                style: TextStyle(height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}
