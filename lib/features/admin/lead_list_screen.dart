import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../models/lead_model.dart';
import '../../models/parent_model.dart';
import '../../providers/lead_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/auth_provider.dart';

class LeadListScreen extends StatefulWidget {
  final bool showAppBar;

  const LeadListScreen({
    super.key,
    this.showAppBar = false,
  });

  @override
  State<LeadListScreen> createState() => _LeadListScreenState();
}

class _LeadListScreenState extends State<LeadListScreen> {
  String _searchQuery = '';
  Timer? _debounceTimer;

  // Filters
  String? _selectedArea;
  String? _selectedSubject;
  String? _selectedClass;
  String? _selectedBudgetRange; // 'all' | '<3k' | '3k-5k' | '5k-10k' | '10k+'
  String? _selectedStatus;
  String? _selectedGender;

  // Sorting
  String _sortBy = 'latest'; // 'latest' | 'oldest' | 'budgetHigh' | 'budgetLow'

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      setState(() {
        _searchQuery = query;
      });
    });
  }

  String _formatDate(DateTime dt) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final leadProvider = context.watch<LeadProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final admin = context.read<AuthProvider>().userModel;

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text(
                'Manage Leads',
                style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: StreamBuilder<List<ParentModel>>(
        stream: profileProvider.allParentsStream,
        builder: (context, parentSnapshot) {
          final parents = parentSnapshot.data ?? [];

          return StreamBuilder<List<LeadModel>>(
            stream: leadProvider.allLeadsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error),
                      const SizedBox(height: 16),
                      Text('Error loading leads: ${snapshot.error}'),
                    ],
                  ),
                );
              }

              final leads = snapshot.data ?? [];

              // Filter in memory (including search debounced parameters)
              var filteredLeads = leads.where((lead) {
                // Find parent name to support quick search by parent name
                final parent = parents.firstWhere(
                  (p) => p.uid == lead.parentId,
                  orElse: () => ParentModel(uid: '', name: '', phoneNumber: '', address: '', profileImageUrl: ''),
                );

                // Search query
                final subjectMatch = lead.subjects.any((s) => s.toLowerCase().contains(_searchQuery.toLowerCase()));
                final areaMatch = lead.area.toLowerCase().contains(_searchQuery.toLowerCase());
                final parentNameMatch = parent.name.toLowerCase().contains(_searchQuery.toLowerCase());
                final classMatch = lead.studentClass.toLowerCase().contains(_searchQuery.toLowerCase());
                
                final matchesSearch = subjectMatch || areaMatch || parentNameMatch || classMatch;

                // Area Filter
                if (_selectedArea != null && lead.area != _selectedArea) return false;

                // Subject Filter
                if (_selectedSubject != null && 
                    !lead.subjects.any((s) => s.toLowerCase() == _selectedSubject!.toLowerCase())) {
                  return false;
                }

                // Class Filter
                if (_selectedClass != null && lead.studentClass != _selectedClass) return false;

                // Status Filter
                if (_selectedStatus != null && lead.status.name != _selectedStatus) return false;

                // Gender Filter
                if (_selectedGender != null && lead.preferredTeacherGender != _selectedGender) return false;

                // Budget Filter
                if (_selectedBudgetRange != null) {
                  final budget = lead.budget;
                  if (_selectedBudgetRange == '<3k' && budget >= 3000) return false;
                  if (_selectedBudgetRange == '3k-5k' && (budget < 3000 || budget > 5000)) return false;
                  if (_selectedBudgetRange == '5k-10k' && (budget < 5000 || budget > 10000)) return false;
                  if (_selectedBudgetRange == '10k+' && budget < 10000) return false;
                }

                return matchesSearch;
              }).toList();

              // Sort
              if (_sortBy == 'latest') {
                filteredLeads.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              } else if (_sortBy == 'oldest') {
                filteredLeads.sort((a, b) => a.createdAt.compareTo(b.createdAt));
              } else if (_sortBy == 'budgetHigh') {
                filteredLeads.sort((a, b) => b.budget.compareTo(a.budget));
              } else if (_sortBy == 'budgetLow') {
                filteredLeads.sort((a, b) => a.budget.compareTo(b.budget));
              }

              // Extract unique parameters for filter lists
              final allAreas = leads.map((l) => l.area).toSet().toList()..sort();
              final allSubjects = leads.expand((l) => l.subjects).toSet().toList()..sort();
              final allClasses = leads.map((l) => l.studentClass).toSet().toList()..sort();

              return Column(
                children: [
                  // Filter header view
                  _buildFilterPanel(allAreas, allSubjects, allClasses),

                  // Leads List
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        await Future.delayed(const Duration(milliseconds: 500));
                      },
                      child: filteredLeads.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filteredLeads.length,
                              itemBuilder: (context, index) {
                                final lead = filteredLeads[index];
                                final parent = parents.firstWhere(
                                  (p) => p.uid == lead.parentId,
                                  orElse: () => ParentModel(uid: '', name: 'Parent', phoneNumber: '', address: '', profileImageUrl: ''),
                                );
                                return _buildLeadCard(context, lead, parent, admin);
                              },
                            ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFilterPanel(List<String> areas, List<String> subjects, List<String> classes) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          // Search Box with Debouncing callback
          TextField(
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search by subject, area, or parent name...',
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
          const SizedBox(height: 10),

          // Filters Row 1
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedArea,
                  isExpanded: true,
                  hint: const Text('Area', style: TextStyle(fontSize: 11)),
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Areas', style: TextStyle(fontSize: 11))),
                    ...areas.map((a) => DropdownMenuItem(value: a, child: Text(a, style: TextStyle(fontSize: 11)))),
                  ],
                  onChanged: (val) => setState(() => _selectedArea = val),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedSubject,
                  isExpanded: true,
                  hint: const Text('Subject', style: TextStyle(fontSize: 11)),
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Subs', style: TextStyle(fontSize: 11))),
                    ...subjects.map((s) => DropdownMenuItem(value: s, child: Text(s, style: TextStyle(fontSize: 11)))),
                  ],
                  onChanged: (val) => setState(() => _selectedSubject = val),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedClass,
                  isExpanded: true,
                  hint: const Text('Class', style: TextStyle(fontSize: 11)),
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Classes', style: TextStyle(fontSize: 11))),
                    ...classes.map((c) => DropdownMenuItem(value: c, child: Text(c, style: TextStyle(fontSize: 11)))),
                  ],
                  onChanged: (val) => setState(() => _selectedClass = val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Filters Row 2
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedBudgetRange,
                  isExpanded: true,
                  hint: const Text('Budget', style: TextStyle(fontSize: 11)),
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All Budgets', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem(value: '<3k', child: Text('< Rs.3k', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem(value: '3k-5k', child: Text('Rs.3k-5k', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem(value: '5k-10k', child: Text('Rs.5k-10k', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem(value: '10k+', child: Text('Rs.10k+', style: TextStyle(fontSize: 11))),
                  ],
                  onChanged: (val) => setState(() => _selectedBudgetRange = val),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedStatus,
                  isExpanded: true,
                  hint: const Text('Status', style: TextStyle(fontSize: 11)),
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Status', style: TextStyle(fontSize: 11))),
                    ...LeadStatus.values.map((s) => DropdownMenuItem(
                          value: s.name,
                          child: Text(s.name.replaceAll('newLead', 'New'), style: const TextStyle(fontSize: 11)),
                        )),
                  ],
                  onChanged: (val) => setState(() => _selectedStatus = val),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _sortBy,
                  isExpanded: true,
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
                  items: const [
                    DropdownMenuItem(value: 'latest', child: Text('Latest', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem(value: 'oldest', child: Text('Oldest', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem(value: 'budgetHigh', child: Text('Budget ↓', style: TextStyle(fontSize: 11))),
                    DropdownMenuItem(value: 'budgetLow', child: Text('Budget ↑', style: TextStyle(fontSize: 11))),
                  ],
                  onChanged: (val) => setState(() => _sortBy = val ?? 'latest'),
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
            const Icon(Icons.receipt_long_rounded, size: 64, color: AppColors.textLight),
            const SizedBox(height: 16),
            Text(
              'No Requests Available',
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'No matching tuition requirements found.',
              style: TextStyle(color: AppColors.textLight),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeadCard(BuildContext context, LeadModel lead, ParentModel parent, dynamic admin) {
    final theme = Theme.of(context);
    final leadProvider = context.read<LeadProvider>();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      elevation: 0,
      child: InkWell(
        onTap: () => context.push('/lead-details/${lead.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Class & Status Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${lead.studentClass} (${lead.board})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  _buildStatusBadge(lead.status),
                ],
              ),
              const SizedBox(height: 6),
              
              // Parent Name & Area
              Text(
                'Parent: ${parent.name} • Area: ${lead.area}',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
              ),
              const Divider(height: 24),

              // Subjects wrap
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: lead.subjects.map((sub) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withAlpha(15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.primaryBlue.withAlpha(50)),
                    ),
                    child: Text(
                      sub,
                      style: const TextStyle(fontSize: 11, color: AppColors.primaryBlue, fontWeight: FontWeight.bold),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Timing, Budget & Assigned Teachers Count
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Budget: Rs. ${lead.budget.toInt()}/month',
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Timing: ${lead.preferredTiming}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  Text(
                    'Teachers: ${lead.assignedTeacherIds.length}/10 assigned',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: lead.assignedTeacherIds.length >= 8 ? AppColors.error : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Card Bottom actions (Archive lead button)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Posted on: ${_formatDate(lead.createdAt)}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textLight),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.archive_outlined, size: 16),
                    label: const Text('Archive', style: TextStyle(fontSize: 12)),
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Archive Lead?'),
                          content: const Text('Are you sure you want to archive this requirement? It will be hidden from lists instead of deleted.'),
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
                          // Log admin action
                          await leadProvider.logAdminActivity(
                            admin?.uid ?? 'Admin',
                            admin?.displayName ?? 'Admin',
                            'Lead Archived',
                            'Lead ID: ${lead.id} was archived by admin.',
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Lead archived successfully.')),
                            );
                          }
                        }
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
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
}
