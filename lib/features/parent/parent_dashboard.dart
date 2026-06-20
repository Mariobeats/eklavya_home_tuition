import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../models/lead_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import 'parent_profile_screen.dart';

class ParentDashboard extends StatefulWidget {
  const ParentDashboard({super.key});

  @override
  State<ParentDashboard> createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboard> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final uid = authProvider.userModel?.uid ?? '';
    final name = authProvider.userModel?.displayName ?? 'Parent';

    // List of screens to display in tabs
    final List<Widget> screens = [
      _buildHomeTab(context, uid, name),
      _buildRequestsTab(context, uid),
      const ParentProfileScreen(showAppBar: false),
      _buildSettingsTab(context),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.school, color: AppColors.primaryBlue, size: 24),
            const SizedBox(width: 8),
            Text(
              'EKLAVYA',
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.bold,
                fontSize: 18,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {},
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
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
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.article_outlined),
            selectedIcon: Icon(Icons.article_rounded),
            label: 'My Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context, String uid, String name) {
    final theme = Theme.of(context);
    final leadProvider = context.read<LeadProvider>();

    return StreamBuilder<List<LeadModel>>(
      stream: leadProvider.getParentLeadsStream(uid),
      builder: (context, snapshot) {
        final leads = snapshot.data ?? [];
        
        // Compute summary metrics
        final totalRequests = leads.length;
        final activeRequests = leads.where((l) => l.status != LeadStatus.closed && l.status != LeadStatus.converted).length;
        
        // Total unique teachers assigned across active leads
        final uniqueTeachers = leads
            .expand((l) => l.assignedTeacherIds)
            .toSet()
            .length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Welcome Header
              Text(
                'Welcome Back,',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                name,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),

              // Action Banner Card
              Card(
                color: AppColors.primaryBlue,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Need a Tutors for your Child?',
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Post your requirements and get verified teachers for CBSE, ICSE, or State boards.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Colors.white.withAlpha(200),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryBlue,
                          minimumSize: const Size(180, 48),
                        ),
                        onPressed: () => context.push('/parent/create-lead'),
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        label: const Text('Post Requirement'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Summary Section
              Text(
                'Tuition Overview',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      context,
                      title: 'Total Posted',
                      value: '$totalRequests',
                      icon: Icons.list_alt_rounded,
                      color: AppColors.accentBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      context,
                      title: 'Active Requests',
                      value: '$activeRequests',
                      icon: Icons.pending_actions_rounded,
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              _buildMetricCard(
                context,
                title: 'Assigned Teachers',
                value: '$uniqueTeachers',
                icon: Icons.person_search_rounded,
                color: AppColors.success,
                isWide: true,
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    bool isWide = false,
  }) {
    final content = Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: content,
    );
  }

  Widget _buildRequestsTab(BuildContext context, String uid) {
    final theme = Theme.of(context);
    final leadProvider = context.read<LeadProvider>();

    return StreamBuilder<List<LeadModel>>(
      stream: leadProvider.getParentLeadsStream(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final leads = snapshot.data ?? [];
        
        if (leads.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.receipt_long_rounded, size: 64, color: AppColors.textLight),
                const SizedBox(height: 16),
                Text(
                  'No requests posted yet',
                  style: theme.textTheme.titleLarge?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                CustomButton(
                  text: 'Post Your First Requirement',
                  onPressed: () => context.push('/parent/create-lead'),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(20.0),
          itemCount: leads.length,
          itemBuilder: (context, index) {
            final lead = leads[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Class details
                        Text(
                          lead.studentClass,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        // Status Badge
                        _buildStatusBadge(lead.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    
                    // Board & Subjects List
                    Text(
                      'Board: ${lead.board}',
                      style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Subjects: ${lead.subjects.join(", ")}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const Divider(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Budget & Timing
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Estimated Budget', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
                            Text(
                              'Rs. ${lead.budget.toInt()}/month',
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                        
                        // Area
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Area', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
                            Row(
                              children: [
                                const Icon(Icons.location_on_rounded, color: AppColors.error, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  lead.area,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatusBadge(LeadStatus status) {
    Color color = AppColors.textLight;
    String text = status.name;

    switch (status) {
      case LeadStatus.newLead:
        color = AppColors.accentBlue;
        text = 'New';
        break;
      case LeadStatus.assigned:
        color = Colors.indigo;
        text = 'Assigned';
        break;
      case LeadStatus.interested:
        color = AppColors.warning;
        text = 'Interested';
        break;
      case LeadStatus.contacted:
        color = Colors.teal;
        text = 'Contacted';
        break;
      case LeadStatus.demoScheduled:
        color = Colors.purple;
        text = 'Demo Scheduled';
        break;
      case LeadStatus.converted:
        color = AppColors.success;
        text = 'Converted';
        break;
      case LeadStatus.closed:
        color = AppColors.textLight;
        text = 'Closed';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(100), width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildSettingsTab(BuildContext context) {
    final authProvider = context.read<AuthProvider>();
    
    return ListView(
      padding: const EdgeInsets.all(24.0),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.support_agent_rounded, color: AppColors.primaryBlue),
                title: const Text('Contact Support'),
                subtitle: const Text('Need help? Talk to Eklavya Admin'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () {},
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded, color: AppColors.primaryBlue),
                title: const Text('About Eklavya'),
                subtitle: const Text('Version 1.0.0'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () {},
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        CustomButton(
          text: 'Logout',
          isOutlined: true,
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
}
