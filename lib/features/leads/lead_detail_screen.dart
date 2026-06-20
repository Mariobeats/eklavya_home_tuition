import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/services/teacher_matching_service.dart';
import '../../models/lead_model.dart';
import '../../models/lead_secure_model.dart';
import '../../models/parent_model.dart';
import '../../models/teacher_model.dart';
import '../../models/assignment_model.dart';
import '../../models/lead_history_model.dart';
import '../../models/lead_note_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../providers/profile_provider.dart';

class LeadDetailScreen extends StatefulWidget {
  final String leadId;

  const LeadDetailScreen({
    super.key,
    required this.leadId,
  });

  @override
  State<LeadDetailScreen> createState() => _LeadDetailScreenState();
}

class _LeadDetailScreenState extends State<LeadDetailScreen> {
  final TextEditingController _noteController = TextEditingController();
  bool _isEditingStatus = false;
  LeadStatus? _selectedStatus;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _launchWhatsApp(String phoneNumber, String message) async {
    var cleanPhone = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.length == 10) {
      cleanPhone = '91$cleanPhone';
    }
    final Uri url = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not launch WhatsApp. Please check if WhatsApp is installed.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _launchCall(String phoneNumber) async {
    final Uri url = Uri.parse('tel:$phoneNumber');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not make a call.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showAddNoteDialog(BuildContext context, String leadId, dynamic admin) {
    _noteController.clear();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Admin Note', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
          content: TextField(
            controller: _noteController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Enter internal notes, follow-up updates, parent requests...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final text = _noteController.text.trim();
                if (text.isEmpty) return;

                final noteProvider = context.read<LeadProvider>();
                final newNote = LeadNoteModel(
                  id: UniqueKey().toString(),
                  leadId: leadId,
                  adminId: admin?.uid ?? 'Admin',
                  adminName: admin?.displayName ?? 'Admin',
                  note: text,
                  createdAt: DateTime.now(),
                );

                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                final success = await noteProvider.addLeadNote(newNote);
                if (success) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Note added successfully.')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _showEditNoteDialog(BuildContext context, LeadNoteModel note) {
    _noteController.text = note.note;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Admin Note', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
          content: TextField(
            controller: _noteController,
            maxLines: 4,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final text = _noteController.text.trim();
                if (text.isEmpty) return;

                final noteProvider = context.read<LeadProvider>();
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                final success = await noteProvider.updateLeadNote(note.id, text);
                if (success) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Note updated successfully.')),
                  );
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final leadProvider = context.watch<LeadProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final authProvider = context.watch<AuthProvider>();
    final admin = authProvider.userModel;
    final isAdmin = admin?.role == 'admin';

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
            appBar: AppBar(title: const Text('Lead Details')),
            body: const Center(
              child: Text('Lead not found or has been deleted.'),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Lead Details',
              style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
            ),
            actions: [
              if (isAdmin && !lead.isArchived)
                IconButton(
                  icon: const Icon(Icons.archive_outlined, color: AppColors.error),
                  tooltip: 'Archive Lead',
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Archive Lead?'),
                        content: const Text('Are you sure you want to archive this lead requirement?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Archive', style: TextStyle(color: AppColors.error)),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && context.mounted) {
                      final success = await leadProvider.archiveLead(lead.id);
                      if (success && context.mounted) {
                        await leadProvider.logAdminActivity(
                          admin?.uid ?? 'Admin',
                          admin?.displayName ?? 'Admin',
                          'Lead Archived',
                          'Lead ID: ${lead.id} archived.',
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Lead archived successfully.')),
                          );
                          GoRouter.of(context).pop();
                        }
                      }
                    }
                  },
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildOverviewCard(context, lead, leadProvider, admin),
                const SizedBox(height: 16),
                _buildRequirementsCard(context, lead),
                const SizedBox(height: 16),
                if (isAdmin)
                  FutureBuilder<LeadSecureModel?>(
                    future: leadProvider.getLeadSecureDetails(lead.id),
                    builder: (context, secureSnapshot) {
                      final secureDetails = secureSnapshot.data;

                      return FutureBuilder<ParentModel?>(
                        future: profileProvider.parentRepository.getParentProfile(lead.parentId),
                        builder: (context, parentSnapshot) {
                          final parent = parentSnapshot.data;
                          return _buildParentDetailsCard(context, parent, secureDetails);
                        },
                      );
                    },
                  ),
                const SizedBox(height: 16),
                if (isAdmin)
                  StreamBuilder<List<AssignmentModel>>(
                    stream: leadProvider.getLeadAssignmentsStream(lead.id),
                    builder: (context, assignmentsSnapshot) {
                      final assignments = assignmentsSnapshot.data ?? [];
                      
                      return StreamBuilder<List<TeacherModel>>(
                        stream: profileProvider.allTeachersStream,
                        builder: (context, teachersSnapshot) {
                          final allTeachers = teachersSnapshot.data ?? [];
                          return StreamBuilder<List<LeadModel>>(
                            stream: leadProvider.allLeadsStream,
                            builder: (context, leadsSnapshot) {
                              final allLeads = leadsSnapshot.data ?? [];
                              return _buildAssignedTeachersCard(
                                context,
                                lead,
                                assignments,
                                allTeachers,
                                allLeads,
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                const SizedBox(height: 16),
                if (isAdmin) _buildNotesSection(context, lead.id, admin),
                const SizedBox(height: 16),
                if (isAdmin) _buildTimelineSection(context, lead.id),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverviewCard(BuildContext context, LeadModel lead, LeadProvider provider, dynamic admin) {
    final theme = Theme.of(context);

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
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'OVERVIEW',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                    letterSpacing: 1.1,
                  ),
                ),
                _buildStatusBadge(lead.status),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Class ${lead.studentClass} (${lead.board})',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Area: ${lead.area} • Created: ${_formatDate(lead.createdAt)}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const Divider(height: 24),
            if (admin?.role == 'admin') ...[
              if (!_isEditingStatus)
                CustomButton(
                  text: 'Change Lead Status',
                  icon: Icons.edit_note_rounded,
                  isOutlined: true,
                  onPressed: () {
                    setState(() {
                      _isEditingStatus = true;
                      _selectedStatus = lead.status;
                    });
                  },
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<LeadStatus>(
                        initialValue: _selectedStatus,
                        items: LeadStatus.values.map((s) {
                          return DropdownMenuItem(
                            value: s,
                            child: Text(s.name.replaceAll('newLead', 'New')),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedStatus = val;
                          });
                        },
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      icon: const Icon(Icons.check),
                      onPressed: () async {
                        if (_selectedStatus != null && _selectedStatus != lead.status) {
                          final messenger = ScaffoldMessenger.of(context);
                          final success = await provider.updateLeadStatus(lead.id, _selectedStatus!);
                          if (success) {
                            await provider.logAdminActivity(
                              admin?.uid ?? 'Admin',
                              admin?.displayName ?? 'Admin',
                              'Status Updated',
                              'Lead ID: ${lead.id} status changed to ${_selectedStatus!.name}',
                            );
                            messenger.showSnackBar(
                              const SnackBar(content: Text('Status updated successfully.')),
                            );
                          }
                        }
                        setState(() {
                          _isEditingStatus = false;
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.error),
                      onPressed: () {
                        setState(() {
                          _isEditingStatus = false;
                        });
                      },
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRequirementsCard(BuildContext context, LeadModel lead) {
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
          children: [
            Text(
              'REQUIREMENT DETAILS',
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryBlue,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Subjects Requested:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: lead.subjects.map((sub) {
                return Chip(
                  label: Text(sub, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  backgroundColor: AppColors.primaryBlue.withAlpha(15),
                  side: BorderSide(color: AppColors.primaryBlue.withAlpha(40)),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
            const Divider(height: 32),
            _buildDetailRow(Icons.people_alt_outlined, 'Preferred Teacher Gender', lead.preferredTeacherGender),
            const SizedBox(height: 12),
            _buildDetailRow(Icons.currency_rupee_rounded, 'Monthly Budget', 'Rs. ${lead.budget.toInt()} / month'),
            const SizedBox(height: 12),
            _buildDetailRow(Icons.schedule_rounded, 'Preferred Timing', lead.preferredTiming),
          ],
        ),
      ),
    );
  }

  Widget _buildParentDetailsCard(BuildContext context, ParentModel? parent, LeadSecureModel? secureDetails) {
    if (parent == null && secureDetails == null) {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
        child: const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Loading parent secure details...', style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    final parentName = parent?.name ?? secureDetails?.studentName ?? 'Parent';
    final parentPhone = parent?.phoneNumber ?? 'N/A';
    final parentAddress = secureDetails?.address ?? parent?.address ?? 'N/A';
    final notes = secureDetails?.additionalNotes ?? 'No additional notes provided.';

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
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PARENT & CONTACT INFO (SECURE)',
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                    letterSpacing: 1.1,
                  ),
                ),
                const Icon(Icons.security_rounded, color: AppColors.success, size: 18),
              ],
            ),
            const SizedBox(height: 16),
            _buildDetailRow(Icons.person_rounded, 'Student Name', secureDetails?.studentName ?? 'N/A'),
            const SizedBox(height: 12),
            _buildDetailRow(Icons.supervisor_account_rounded, 'Parent Name', parentName),
            const SizedBox(height: 12),
            _buildDetailRow(Icons.phone_iphone_rounded, 'Phone Number', parentPhone),
            const SizedBox(height: 12),
            _buildDetailRow(Icons.location_on_rounded, 'Address', parentAddress),
            const SizedBox(height: 12),
            _buildDetailRow(Icons.description_outlined, 'Additional Notes', notes),
            const Divider(height: 32),
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    text: 'Call Parent',
                    icon: Icons.phone_rounded,
                    onPressed: parentPhone == 'N/A' ? null : () => _launchCall(parentPhone),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    text: 'WhatsApp',
                    icon: Icons.chat_rounded,
                    isOutlined: true,
                    onPressed: parentPhone == 'N/A'
                        ? null
                        : () => _launchWhatsApp(
                              parentPhone,
                              'Hello $parentName, this is Eklavya Home Tuition regarding your request for Class ${secureDetails?.studentName ?? ""} tuition.',
                            ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignedTeachersCard(
    BuildContext context,
    LeadModel lead,
    List<AssignmentModel> assignments,
    List<TeacherModel> allTeachers,
    List<LeadModel> allLeads,
  ) {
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
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ASSIGNED TEACHERS (${assignments.length}/10)',
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                    letterSpacing: 1.1,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primaryBlue),
                  onPressed: lead.assignedTeacherIds.length >= 10
                      ? null
                      : () => context.push('/admin/assign-teacher/${lead.id}'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (assignments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16.0),
                child: Text(
                  'No teachers assigned yet. Click the "+" icon to run matching algorithm and assign.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: assignments.length,
                itemBuilder: (context, index) {
                  final assignment = assignments[index];
                  final teacher = allTeachers.firstWhere(
                    (t) => t.uid == assignment.teacherId,
                    orElse: () => TeacherModel(
                      uid: assignment.teacherId,
                      name: 'Unknown Teacher',
                      phoneNumber: '',
                      qualification: '',
                      experience: 0,
                      fees: 0.0,
                      teachingMode: '',
                      subjects: [],
                      classes: [],
                      selectedAreas: [],
                      profileImageUrl: '',
                      about: '',
                    ),
                  );

                  final matchResults = TeacherMatchingService.findMatchingTeachers(
                    lead: lead,
                    allTeachers: allTeachers,
                    allLeads: allLeads,
                  );

                  final match = matchResults.firstWhere(
                    (m) => m.teacher.uid == teacher.uid,
                    orElse: () => TeacherMatchResult(
                      teacher: teacher,
                      score: 0,
                      explanation: 'Score breakdown unavailable',
                    ),
                  );

                  return Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(12),
                      color: AppColors.border.withAlpha(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              teacher.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            _buildAssignmentStatusBadge(assignment.status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${teacher.qualification} • ${teacher.experience} Years Exp',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Match Score: ${match.score}',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryBlue, fontSize: 12),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                match.explanation,
                                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            IconButton.filledTonal(
                              icon: const Icon(Icons.phone_rounded, size: 16),
                              onPressed: teacher.phoneNumber.isEmpty
                                  ? null
                                  : () => _launchCall(teacher.phoneNumber),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              icon: const Icon(Icons.chat_rounded, size: 16),
                              onPressed: teacher.phoneNumber.isEmpty
                                  ? null
                                  : () => _launchWhatsApp(
                                        teacher.phoneNumber,
                                        'Hello ${teacher.name}, this is Eklavya Home Tuition regarding your assignment for Class ${lead.studentClass} tuition requirement in ${lead.area}.',
                                      ),
                            ),
                            const Spacer(),
                            if (teacher.verificationStatus == 'Verified')
                              const Row(
                                children: [
                                  Icon(Icons.verified_user_rounded, color: AppColors.success, size: 16),
                                  SizedBox(width: 4),
                                  Text('Verified Teacher', style: TextStyle(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.bold)),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesSection(BuildContext context, String leadId, dynamic admin) {
    final noteProvider = context.read<LeadProvider>();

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
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'COLLABORATIVE ADMIN NOTES',
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                    letterSpacing: 1.1,
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.add_comment_rounded, size: 16),
                  label: const Text('Add Note', style: TextStyle(fontSize: 12)),
                  onPressed: () => _showAddNoteDialog(context, leadId, admin),
                ),
              ],
            ),
            const SizedBox(height: 8),
            StreamBuilder<List<LeadNoteModel>>(
              stream: noteProvider.getLeadNotesStream(leadId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final notes = snapshot.data ?? [];
                if (notes.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Text(
                      'No admin notes added yet.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    final isMyNote = note.adminId == admin?.uid;

                    return Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.border.withAlpha(15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                note.adminName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primaryBlue),
                              ),
                              Text(
                                _formatDate(note.createdAt),
                                style: const TextStyle(fontSize: 10, color: AppColors.textLight),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            note.note,
                            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.3),
                          ),
                          if (isMyNote) ...[
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(40, 20)),
                                  onPressed: () => _showEditNoteDialog(context, note),
                                  child: const Text('Edit', style: TextStyle(fontSize: 11)),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(40, 20),
                                    foregroundColor: AppColors.error,
                                  ),
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Delete Note?'),
                                        content: const Text('Are you sure you want to delete this note? This action is permanent.'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, true),
                                            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
                                          ),
                                        ],
                                      ),
                                    );

                                    if (confirm == true) {
                                      await noteProvider.deleteLeadNote(note.id);
                                    }
                                  },
                                  child: const Text('Delete', style: TextStyle(fontSize: 11)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineSection(BuildContext context, String leadId) {
    final provider = context.read<LeadProvider>();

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
          children: [
            Text(
              'LEAD ACTIVITY TIMELINE',
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryBlue,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 16),
            StreamBuilder<List<LeadHistoryModel>>(
              stream: provider.getLeadHistoryStream(leadId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final history = snapshot.data ?? [];
                if (history.isEmpty) {
                  return const Text('No activity log available.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13));
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    final item = history[index];
                    final isLast = index == history.length - 1;

                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryBlue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              if (!isLast)
                                Expanded(
                                  child: Container(
                                    width: 2,
                                    color: AppColors.border,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.action,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'By ${item.performedBy} • ${_formatDate(item.timestamp)}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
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
        text = 'Demo';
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(80), width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildAssignmentStatusBadge(AssignmentStatus status) {
    Color color = AppColors.textLight;
    String text = status.name;

    switch (status) {
      case AssignmentStatus.assigned:
        color = Colors.indigo;
        text = 'Assigned';
        break;
      case AssignmentStatus.interested:
        color = AppColors.success;
        text = 'Interested';
        break;
      case AssignmentStatus.notInterested:
        color = AppColors.error;
        text = 'Rejected';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(80), width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
