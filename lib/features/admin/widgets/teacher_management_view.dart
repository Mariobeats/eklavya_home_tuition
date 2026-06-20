import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/contact_button.dart';
import '../../../models/teacher_model.dart';
import '../../../models/assignment_model.dart';
import '../../../models/lead_model.dart';
import '../../../providers/lead_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../../providers/auth_provider.dart';

class TeacherManagementView extends StatefulWidget {
  const TeacherManagementView({super.key});

  @override
  State<TeacherManagementView> createState() => _TeacherManagementViewState();
}

class _TeacherManagementViewState extends State<TeacherManagementView> {
  String _searchQuery = '';
  String? _selectedSubject;
  String? _selectedArea;
  String? _selectedStatus;
  String _sortBy = 'name'; // 'name' | 'experience' | 'fees'

  int _calculateCompletion(TeacherModel teacher) {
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
    return ((score / 10) * 100).round();
  }

  String _formatDate(DateTime dt) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final leadProvider = context.watch<LeadProvider>();

    return StreamBuilder<List<TeacherModel>>(
      stream: profileProvider.allTeachersStream,
      builder: (context, teacherSnapshot) {
        if (teacherSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (teacherSnapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error),
                const SizedBox(height: 16),
                Text('Error loading teachers: ${teacherSnapshot.error}'),
              ],
            ),
          );
        }

        final teachers = teacherSnapshot.data ?? [];

        return StreamBuilder<List<LeadModel>>(
          stream: leadProvider.allLeadsStream,
          builder: (context, leadSnapshot) {
            final allLeads = leadSnapshot.data ?? [];

            // Filter Teachers
            var filteredTeachers = teachers.where((teacher) {
              // Search Query
              final nameMatch = teacher.name.toLowerCase().contains(_searchQuery.toLowerCase());
              final phoneMatch = teacher.phoneNumber.contains(_searchQuery);
              final subjectMatch = teacher.subjects.any((s) => s.toLowerCase().contains(_searchQuery.toLowerCase()));
              final classMatch = teacher.classes.any((c) => c.toLowerCase().contains(_searchQuery.toLowerCase()));
              final areaMatch = teacher.selectedAreas.any((a) => a.toLowerCase().contains(_searchQuery.toLowerCase()));
              
              final matchesSearch = nameMatch || phoneMatch || subjectMatch || classMatch || areaMatch;

              // Subject Filter
              final matchesSubject = _selectedSubject == null || 
                  teacher.subjects.any((s) => s.toLowerCase() == _selectedSubject!.toLowerCase());

              // Area Filter
              final matchesArea = _selectedArea == null || 
                  teacher.selectedAreas.contains(_selectedArea);

              // Status Filter
              final matchesStatus = _selectedStatus == null || 
                  teacher.verificationStatus == _selectedStatus;

              return matchesSearch && matchesSubject && matchesArea && matchesStatus;
            }).toList();

            // Sort Teachers
            if (_sortBy == 'name') {
              filteredTeachers.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
            } else if (_sortBy == 'experience') {
              filteredTeachers.sort((a, b) => b.experience.compareTo(a.experience));
            } else if (_sortBy == 'fees') {
              filteredTeachers.sort((a, b) => a.fees.compareTo(b.fees));
            }

            // Extract unique areas & subjects for dropdowns
            final allAreas = teachers.expand((t) => t.selectedAreas).toSet().toList()..sort();
            final allSubjects = teachers.expand((t) => t.subjects).toSet().toList()..sort();

            return Column(
              children: [
                // Search & Filters Header
                _buildSearchAndFilterHeader(allAreas, allSubjects),

                // Live Teacher Cards
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      await Future.delayed(const Duration(milliseconds: 500));
                    },
                    child: filteredTeachers.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredTeachers.length,
                            itemBuilder: (context, index) {
                              final teacher = filteredTeachers[index];
                              return _buildTeacherCard(context, teacher, allLeads);
                            },
                          ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSearchAndFilterHeader(List<String> areas, List<String> subjects) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          // Search Bar
          TextField(
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search teacher by name, phone, subject, area...',
              prefixIcon: const Icon(Icons.search_rounded),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 12),
          
          // Filters row
          Row(
            children: [
              // Subject Filter
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedSubject,
                  isExpanded: true,
                  hint: const Text('Subject', style: TextStyle(fontSize: 11)),
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: [
                    const DropdownMenuItem<String>(value: null, child: Text('All Subs', style: TextStyle(fontSize: 11))),
                    ...subjects.map((s) => DropdownMenuItem<String>(value: s, child: Text(s, style: TextStyle(fontSize: 11)))),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedSubject = val;
                    });
                  },
                ),
              ),
              const SizedBox(width: 6),

              // Area Filter
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedArea,
                  isExpanded: true,
                  hint: const Text('Area', style: TextStyle(fontSize: 11)),
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: [
                    const DropdownMenuItem<String>(value: null, child: Text('All Areas', style: TextStyle(fontSize: 11))),
                    ...areas.map((a) => DropdownMenuItem<String>(value: a, child: Text(a, style: TextStyle(fontSize: 11)))),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedArea = val;
                    });
                  },
                ),
              ),
              const SizedBox(width: 6),

              // Status Filter
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedStatus,
                  isExpanded: true,
                  hint: const Text('Status', style: TextStyle(fontSize: 11)),
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: const [
                    DropdownMenuItem<String>(value: null, child: Text('All Status', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem<String>(value: 'Pending', child: Text('Pending', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem<String>(value: 'Verified', child: Text('Verified', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem<String>(value: 'Rejected', child: Text('Rejected', style: TextStyle(fontSize: 11))),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedStatus = val;
                    });
                  },
                ),
              ),
              const SizedBox(width: 6),

              // Sort Filter
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _sortBy,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: const [
                    DropdownMenuItem<String>(value: 'name', child: Text('Name', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem<String>(value: 'experience', child: Text('Exp', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem<String>(value: 'fees', child: Text('Fees', style: TextStyle(fontSize: 11))),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _sortBy = val ?? 'name';
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: 400,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person_search_rounded, size: 64, color: AppColors.textLight),
            const SizedBox(height: 16),
            Text(
              'No Teachers Found',
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try adjusting your search query or filters',
              style: TextStyle(color: AppColors.textLight),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeacherCard(BuildContext context, TeacherModel teacher, List<LeadModel> allLeads) {
    final completion = _calculateCompletion(teacher);
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      elevation: 0,
      child: InkWell(
        onTap: () => _showTeacherDetailsDialog(context, teacher, allLeads),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Photo
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primaryBlue.withAlpha(20),
                    backgroundImage: teacher.profileImageUrl.isNotEmpty 
                        ? NetworkImage(teacher.profileImageUrl) 
                        : null,
                    child: teacher.profileImageUrl.isEmpty 
                        ? const Icon(Icons.person_rounded, color: AppColors.primaryBlue) 
                        : null,
                  ),
                  const SizedBox(width: 16),

                  // Name & Qualification
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              teacher.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            _buildVerificationBadge(teacher.verificationStatus),
                          ],
                        ),
                        Text(
                          '${teacher.qualification} • ${teacher.experience} yrs exp',
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Subjects
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: teacher.subjects.take(3).map((sub) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.border.withAlpha(100),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      sub,
                      style: const TextStyle(fontSize: 11, color: AppColors.textPrimary),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              // Completion bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Profile Completion: $completion%',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                  ),
                  Text(
                    'Fees: Rs. ${teacher.fees.toInt()}/month',
                    style: const TextStyle(fontFamily: 'Outfit', fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerificationBadge(String status) {
    Color color = AppColors.textLight;
    if (status == 'Verified') color = AppColors.success;
    if (status == 'Rejected') color = AppColors.error;
    if (status == 'Pending') color = AppColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(80), width: 1),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  // Teacher Details Dialog with Activity Timeline and Dropdown Verification
  void _showTeacherDetailsDialog(BuildContext context, TeacherModel teacher, List<LeadModel> allLeads) {
    final leadProvider = context.read<LeadProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final adminId = context.read<AuthProvider>().userModel?.uid ?? 'Admin';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return StreamBuilder<List<AssignmentModel>>(
              stream: leadProvider.getTeacherAssignmentsStream(teacher.uid),
              builder: (context, snapshot) {
                final assignments = snapshot.data ?? [];

                // Calculate statistics
                final assignedLeadsCount = assignments.length;
                final interestedLeadsCount = assignments.where((a) => a.status == AssignmentStatus.interested).length;
                final rejectedLeadsCount = assignments.where((a) => a.status == AssignmentStatus.notInterested).length;

                return AlertDialog(
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          teacher.name,
                          style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Profile Info
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 32,
                                backgroundColor: AppColors.primaryBlue.withAlpha(20),
                                backgroundImage: teacher.profileImageUrl.isNotEmpty 
                                    ? NetworkImage(teacher.profileImageUrl) 
                                    : null,
                                child: teacher.profileImageUrl.isEmpty 
                                    ? const Icon(Icons.person, size: 36, color: AppColors.primaryBlue) 
                                    : null,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      teacher.qualification,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                    Text(
                                      '${teacher.experience} Years of Experience',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                                    ),
                                    Text(
                                      'Fees: Rs. ${teacher.fees.toInt()}/month',
                                      style: const TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 32),

                          // Contact Info Card
                          Card(
                            color: AppColors.border.withAlpha(30),
                            elevation: 0,
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  const Icon(Icons.phone, color: AppColors.primaryBlue, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    teacher.phoneNumber,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // WhatsApp launcher
                          Center(
                            child: ContactButton(
                              phoneNumber: teacher.phoneNumber,
                              message: 'Hello ${teacher.name}, this is Eklavya Home Tuition platform. We have home tuition leads matching your profile. Please check your assigned leads inside your Teacher Dashboard.',
                              role: 'teacher',
                              icon: Icons.chat_rounded,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Verification Status Dropdown
                          Text(
                            'Verification Status',
                            style: const TextStyle(fontFamily: 'Outfit', fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: teacher.verificationStatus,
                            decoration: const InputDecoration(
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            items: const [
                              DropdownMenuItem<String>(value: 'Pending', child: Text('Pending')),
                              DropdownMenuItem<String>(value: 'Verified', child: Text('Verified')),
                              DropdownMenuItem<String>(value: 'Rejected', child: Text('Rejected')),
                            ],
                            onChanged: (val) async {
                              if (val != null) {
                                final scaffoldMessenger = ScaffoldMessenger.of(context);
                                final localContext = context;
                                
                                await profileProvider.updateTeacherVerification(teacher.uid, val, adminId);
                                
                                // Log history event
                                await leadProvider.logLeadHistory(
                                  'global',
                                  'Teacher "${teacher.name}" verification updated to $val',
                                  'Admin',
                                );
                                
                                if (scaffoldMessenger.mounted) {
                                  scaffoldMessenger.showSnackBar(
                                    SnackBar(content: Text('Teacher verification updated to $val')),
                                  );
                                }
                                
                                if (localContext.mounted) {
                                  Navigator.of(localContext).pop();
                                }
                              }
                            },
                          ),
                          const SizedBox(height: 24),

                          // Details section
                          Text(
                            'Subjects Covered',
                            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          Text(teacher.subjects.join(', '), style: const TextStyle(color: AppColors.textSecondary)),
                          const SizedBox(height: 12),
                          Text(
                            'Classes Covered',
                            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          Text(teacher.classes.join(', '), style: const TextStyle(color: AppColors.textSecondary)),
                          const SizedBox(height: 12),
                          Text(
                            'Available Areas',
                            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          Text(teacher.selectedAreas.join(', '), style: const TextStyle(color: AppColors.textSecondary)),
                          const SizedBox(height: 12),
                          Text(
                            'Bio / About',
                            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          Text(teacher.about.isNotEmpty ? teacher.about : 'No Bio Provided', style: const TextStyle(color: AppColors.textSecondary)),
                          const SizedBox(height: 24),

                          // Teacher Activity Timeline
                          Text(
                            'Teacher Activity Timeline',
                            style: const TextStyle(fontFamily: 'Outfit', fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 12),
                          
                          // Timeline summary cards
                          Row(
                            children: [
                              Expanded(
                                child: _buildTimelineStat(
                                  title: 'Assigned',
                                  value: '$assignedLeadsCount',
                                  color: Colors.indigo,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildTimelineStat(
                                  title: 'Interested',
                                  value: '$interestedLeadsCount',
                                  color: AppColors.success,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildTimelineStat(
                                  title: 'Rejected',
                                  value: '$rejectedLeadsCount',
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          if (teacher.verifiedAt != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Row(
                                children: [
                                  const Icon(Icons.verified_user_rounded, size: 14, color: AppColors.success),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Verified on: ${_formatDate(teacher.verifiedAt!)}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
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
          },
        );
      },
    );
  }

  Widget _buildTimelineStat({
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      color: color.withAlpha(20),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: color.withAlpha(80), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
