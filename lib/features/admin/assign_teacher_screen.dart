import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/services/teacher_matching_service.dart';
import '../../models/lead_model.dart';
import '../../models/teacher_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../providers/profile_provider.dart';

class AssignTeacherScreen extends StatefulWidget {
  final String leadId;

  const AssignTeacherScreen({
    super.key,
    required this.leadId,
  });

  @override
  State<AssignTeacherScreen> createState() => _AssignTeacherScreenState();
}

class _AssignTeacherScreenState extends State<AssignTeacherScreen> {
  final Set<String> _selectedTeacherIds = {};
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final leadProvider = context.watch<LeadProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final authProvider = context.watch<AuthProvider>();
    final admin = authProvider.userModel;

    return FutureBuilder<LeadModel?>(
      future: leadProvider.getLead(widget.leadId),
      builder: (context, leadSnapshot) {
        if (leadSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final lead = leadSnapshot.data;
        if (lead == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Assign Teachers')),
            body: const Center(
              child: Text('Lead not found or has been deleted.'),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Smart Teacher Matching',
              style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
            ),
          ),
          body: StreamBuilder<List<TeacherModel>>(
            stream: profileProvider.allTeachersStream,
            builder: (context, teachersSnapshot) {
              if (teachersSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final allTeachers = teachersSnapshot.data ?? [];

              return StreamBuilder<List<LeadModel>>(
                stream: leadProvider.allLeadsStream,
                builder: (context, leadsSnapshot) {
                  if (leadsSnapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final allLeads = leadsSnapshot.data ?? [];

                  // Run smart matching service
                  final matchingResults = TeacherMatchingService.findMatchingTeachers(
                    lead: lead,
                    allTeachers: allTeachers,
                    allLeads: allLeads,
                  );

                  return Column(
                    children: [
                      // Lead summary card at top
                      _buildLeadSummaryHeader(context, lead),
                      
                      // Match Results List
                      Expanded(
                        child: matchingResults.isEmpty
                            ? _buildEmptyState()
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                itemCount: matchingResults.length,
                                itemBuilder: (context, index) {
                                  final matchResult = matchingResults[index];
                                  final teacher = matchResult.teacher;
                                  final isAlreadyAssigned = lead.assignedTeacherIds.contains(teacher.uid);

                                  return _buildTeacherMatchCard(
                                    context,
                                    matchResult,
                                    isAlreadyAssigned,
                                    lead,
                                  );
                                },
                              ),
                      ),
                      
                      // Bottom assignment bar
                      _buildBottomActionPanel(context, lead, leadProvider, admin),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildLeadSummaryHeader(BuildContext context, LeadModel lead) {
    final theme = Theme.of(context);

    return Container(
      color: AppColors.primaryBlue.withAlpha(10),
      padding: const EdgeInsets.all(16.0),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.primaryBlue.withAlpha(50)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TARGET REQUIREMENT',
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Class ${lead.studentClass} (${lead.board})',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Subjects: ${lead.subjects.join(", ")}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                'Area: ${lead.area} • Budget: Rs. ${lead.budget.toInt()}/month',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeacherMatchCard(
    BuildContext context,
    TeacherMatchResult matchResult,
    bool isAlreadyAssigned,
    LeadModel lead,
  ) {
    final teacher = matchResult.teacher;
    final isSelected = _selectedTeacherIds.contains(teacher.uid);
    final limitReached = (lead.assignedTeacherIds.length + _selectedTeacherIds.length) >= 10;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected
              ? AppColors.primaryBlue
              : isAlreadyAssigned
                  ? AppColors.border.withAlpha(100)
                  : AppColors.border,
          width: isSelected ? 2 : 1,
        ),
      ),
      elevation: 0,
      color: isAlreadyAssigned ? AppColors.border.withAlpha(30) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Select checkbox or already assigned badge
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: isAlreadyAssigned
                  ? const Icon(Icons.check_circle_rounded, color: Colors.grey, size: 24)
                  : Checkbox(
                      value: isSelected,
                      onChanged: isSavingOrLimitBlocked(isAlreadyAssigned, isSelected, limitReached)
                          ? null
                          : (val) {
                              setState(() {
                                if (val == true) {
                                  _selectedTeacherIds.add(teacher.uid);
                                } else {
                                  _selectedTeacherIds.remove(teacher.uid);
                                }
                              });
                            },
                    ),
            ),
            const SizedBox(width: 8),

            // Profile info & Score breakdown
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          teacher.name,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isAlreadyAssigned ? AppColors.textSecondary : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      
                      // Score Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isAlreadyAssigned
                              ? Colors.grey.withAlpha(30)
                              : AppColors.primaryBlue.withAlpha(20),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Score: ${matchResult.score}',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isAlreadyAssigned ? Colors.grey : AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${teacher.qualification} • ${teacher.experience} yrs exp',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),

                  // Score Explanation Breakdown details
                  Container(
                    width: double.maxFinite,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.border.withAlpha(30),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      matchResult.explanation,
                      style: TextStyle(
                        fontSize: 10,
                        color: isAlreadyAssigned ? AppColors.textLight : AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Subjects Chips
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: teacher.subjects.map((sub) {
                      final isCommon = lead.subjects.any((ls) => ls.toLowerCase() == sub.toLowerCase());
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isCommon
                              ? AppColors.success.withAlpha(15)
                              : AppColors.border.withAlpha(50),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isCommon
                                ? AppColors.success.withAlpha(60)
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          sub,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: isCommon ? FontWeight.bold : FontWeight.normal,
                            color: isCommon ? AppColors.success : AppColors.textSecondary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool isSavingOrLimitBlocked(bool isAlreadyAssigned, bool isSelected, bool limitReached) {
    if (_isSaving) return true;
    if (isAlreadyAssigned) return true;
    if (!isSelected && limitReached) return true;
    return false;
  }

  Widget _buildBottomActionPanel(
    BuildContext context,
    LeadModel lead,
    LeadProvider provider,
    dynamic admin,
  ) {
    final alreadyAssigned = lead.assignedTeacherIds.length;
    final selectedCount = _selectedTeacherIds.length;
    final totalAssignedAfter = alreadyAssigned + selectedCount;
    final limitError = totalAssignedAfter > 10;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20.0),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selection: $selectedCount selected',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      'Total assignments: $totalAssignedAfter / 10 max',
                      style: TextStyle(
                        fontSize: 12,
                        color: limitError ? AppColors.error : AppColors.textSecondary,
                        fontWeight: limitError ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
                if (limitError)
                  const Row(
                    children: [
                      Icon(Icons.warning_rounded, color: AppColors.error, size: 16),
                      SizedBox(width: 4),
                      Text('Max 10 Limit!', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    text: 'Cancel',
                    isOutlined: true,
                    onPressed: _isSaving ? null : () => context.pop(),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _isSaving
                      ? const Center(child: CircularProgressIndicator())
                      : CustomButton(
                          text: 'Assign (${_selectedTeacherIds.length})',
                          onPressed: _selectedTeacherIds.isEmpty || limitError
                              ? null
                              : () async {
                                  final messenger = ScaffoldMessenger.of(context);
                                  final router = GoRouter.of(context);
                                  setState(() {
                                    _isSaving = true;
                                  });

                                  final success = await provider.assignTeachersToLead(
                                    lead.id,
                                    _selectedTeacherIds.toList(),
                                    currentLead: lead,
                                  );

                                  if (success) {
                                    // Log admin activity log
                                    await provider.logAdminActivity(
                                      admin?.uid ?? 'Admin',
                                      admin?.displayName ?? 'Admin',
                                      'Teachers Assigned',
                                      'Assigned ${_selectedTeacherIds.length} teachers to Lead ID: ${lead.id}. Assigned IDs: ${_selectedTeacherIds.join(", ")}',
                                    );

                                    messenger.showSnackBar(
                                      const SnackBar(content: Text('Teachers assigned and notified successfully.')),
                                    );
                                    router.pop();
                                  } else {
                                    messenger.showSnackBar(
                                      SnackBar(content: Text(provider.errorMessage ?? 'Error assigning teachers.')),
                                    );
                                    setState(() {
                                      _isSaving = false;
                                    });
                                  }
                                },
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.people_alt_rounded, size: 48, color: AppColors.textLight),
          const SizedBox(height: 16),
          Text(
            'No matching teachers',
            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          const Text('Create or verify teachers to use matching.', style: TextStyle(color: AppColors.textLight)),
        ],
      ),
    );
  }
}
