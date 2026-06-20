import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../models/lead_model.dart';
import '../../models/assignment_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../providers/profile_provider.dart';
import 'teacher_profile_screen.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final uid = authProvider.userModel?.uid ?? '';
    final name = authProvider.userModel?.displayName ?? 'Teacher';

    // List of screens for bottom navigation tabs
    final List<Widget> screens = [
      _buildHomeTab(context, uid, name),
      _buildLeadsTab(context, uid),
      const TeacherProfileScreen(showAppBar: false),
      _buildSettingsTab(context),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.school, color: AppColors.primaryBlue, size: 24),
            const SizedBox(width: 8),
            const Text(
              'EKLAVYA',
              style: TextStyle(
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
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Assigned Leads',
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
    final profileProvider = context.watch<ProfileProvider>();

    // Calculate profile completion percentage
    int completionPercent = 0;
    final teacher = profileProvider.teacherProfile;
    if (teacher != null) {
      int score = 0;
      if (teacher.name.isNotEmpty) score++;
      if (teacher.qualification.isNotEmpty) score++;
      if (teacher.experience > 0) score++;
      if (teacher.fees > 0) score++;
      if (teacher.teachingMode.isNotEmpty) score++;
      if (teacher.subjects.isNotEmpty) score++;
      if (teacher.classes.isNotEmpty) score++;
      if (teacher.selectedAreas.isNotEmpty) score++;
      if (teacher.about.isNotEmpty) score++;
      if (teacher.profileImageUrl.isNotEmpty) score++;
      
      completionPercent = ((score / 10) * 100).round();
    }

    return StreamBuilder<List<AssignmentModel>>(
      stream: leadProvider.getTeacherAssignmentsStream(uid),
      builder: (context, snapshot) {
        final assignments = snapshot.data ?? [];
        
        final totalAssigned = assignments.length;
        final interestedCount = assignments.where((a) => a.status == AssignmentStatus.interested).length;
        final pendingCount = assignments.where((a) => a.status == AssignmentStatus.assigned).length;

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

              // Profile Completion Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Profile Completion',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Complete your teaching profile to get verified and receive more leads.',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            // Linear progress indicator
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: completionPercent / 100.0,
                                minHeight: 8,
                                backgroundColor: AppColors.border,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  completionPercent == 100 ? AppColors.success : AppColors.primaryBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: completionPercent / 100.0,
                              backgroundColor: AppColors.border,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                completionPercent == 100 ? AppColors.success : AppColors.primaryBlue,
                              ),
                              strokeWidth: 5,
                            ),
                            Text(
                              '$completionPercent%',
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Quick action Edit Profile button if profile not completed
              if (completionPercent < 100) ...[
                CustomButton(
                  text: 'Complete Profile Details',
                  icon: Icons.edit_note_rounded,
                  onPressed: () {
                    setState(() {
                      _currentIndex = 2; // Jump to profile tab
                    });
                  },
                ),
                const SizedBox(height: 28),
              ],

              // Lead Statistics
              Text(
                'My Tuition Stats',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      context,
                      title: 'Total Leads',
                      value: '$totalAssigned',
                      icon: Icons.inventory_2_outlined,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      context,
                      title: 'Interested',
                      value: '$interestedCount',
                      icon: Icons.thumb_up_alt_outlined,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              _buildMetricCard(
                context,
                title: 'Pending Decision',
                value: '$pendingCount',
                icon: Icons.hourglass_empty_rounded,
                color: AppColors.warning,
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
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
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
      ),
    );
  }

  Widget _buildLeadsTab(BuildContext context, String uid) {
    final theme = Theme.of(context);
    final leadProvider = context.read<LeadProvider>();

    return StreamBuilder<List<AssignmentModel>>(
      stream: leadProvider.getTeacherAssignmentsStream(uid),
      builder: (context, assignmentSnapshot) {
        if (assignmentSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final assignments = assignmentSnapshot.data ?? [];
        
        if (assignments.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.assignment_ind_outlined, size: 64, color: AppColors.textLight),
                const SizedBox(height: 16),
                Text(
                  'No leads assigned yet',
                  style: theme.textTheme.titleLarge?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Verification or area matches are required by Admins.',
                  style: TextStyle(color: AppColors.textLight),
                ),
              ],
            ),
          );
        }

        return StreamBuilder<List<LeadModel>>(
          stream: leadProvider.getTeacherLeadsStream(uid),
          builder: (context, leadSnapshot) {
            if (leadSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final leads = leadSnapshot.data ?? [];
            final Map<String, LeadModel> leadMap = {for (var l in leads) l.id: l};

            return ListView.builder(
              padding: const EdgeInsets.all(20.0),
              itemCount: assignments.length,
              itemBuilder: (context, index) {
                final assignment = assignments[index];
                final lead = leadMap[assignment.leadId];

                // If lead document has not replicated/streamed yet
                if (lead == null) return const SizedBox.shrink();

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
                            Text(
                              lead.studentClass,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            _buildAssignmentBadge(assignment.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        
                        Text('Subjects: ${lead.subjects.join(", ")}', style: const TextStyle(fontWeight: FontWeight.w500)),
                        const SizedBox(height: 4),
                        Text('Preferred Board: ${lead.board}', style: const TextStyle(color: AppColors.textSecondary)),
                        Text('Timing: ${lead.preferredTiming}', style: const TextStyle(color: AppColors.textSecondary)),
                        Text('Preferred Gender: ${lead.preferredTeacherGender}', style: const TextStyle(color: AppColors.textSecondary)),
                        
                        const Divider(height: 24),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Offered Fees', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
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
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('Location Area', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_rounded, color: AppColors.error, size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      lead.area,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        
                        // Decision Actions (only show if status is 'assigned')
                        if (assignment.status == AssignmentStatus.assigned) ...[
                          const Divider(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(color: AppColors.error),
                                    minimumSize: const Size(double.infinity, 44),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onPressed: () => _updateStatus(lead.id, uid, AssignmentStatus.notInterested),
                                  icon: const Icon(Icons.close_rounded, size: 16),
                                  label: const Text('Not Interested'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(double.infinity, 44),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onPressed: () => _updateStatus(lead.id, uid, AssignmentStatus.interested),
                                  icon: const Icon(Icons.check_rounded, size: 16),
                                  label: const Text('Interested'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _updateStatus(String leadId, String teacherId, AssignmentStatus status) async {
    final leadProvider = context.read<LeadProvider>();
    final success = await leadProvider.updateAssignmentStatus(leadId, teacherId, status);
    if (success && mounted) {
      final msg = status == AssignmentStatus.interested
          ? 'Marked as Interested! Admin will contact you.'
          : 'Lead marked as Not Interested.';
      final color = status == AssignmentStatus.interested ? AppColors.success : AppColors.error;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildAssignmentBadge(AssignmentStatus status) {
    Color color = AppColors.textLight;
    String text = 'Assigned';

    switch (status) {
      case AssignmentStatus.assigned:
        color = AppColors.accentBlue;
        text = 'Pending';
        break;
      case AssignmentStatus.interested:
        color = AppColors.success;
        text = 'Interested';
        break;
      case AssignmentStatus.notInterested:
        color = AppColors.error;
        text = 'Not Interested';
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
                subtitle: const Text('Ask Admin to update details'),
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
