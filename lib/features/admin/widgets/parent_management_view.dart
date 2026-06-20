import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/contact_button.dart';
import '../../../models/parent_model.dart';
import '../../../models/lead_model.dart';
import '../../../models/lead_history_model.dart';
import '../../../providers/lead_provider.dart';
import '../../../providers/profile_provider.dart';

class ParentManagementView extends StatefulWidget {
  const ParentManagementView({super.key});

  @override
  State<ParentManagementView> createState() => _ParentManagementViewState();
}

class _ParentManagementViewState extends State<ParentManagementView> {
  String _searchQuery = '';
  String? _selectedArea;
  String? _selectedClass;
  String _sortBy = 'latest'; // 'latest' | 'oldest' | 'name'

  String _formatDateTime(DateTime dt) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]}, ${hour.toString().padLeft(2, '0')}:$min $period';
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final leadProvider = context.watch<LeadProvider>();

    return StreamBuilder<List<ParentModel>>(
      stream: profileProvider.allParentsStream,
      builder: (context, parentSnapshot) {
        if (parentSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (parentSnapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error),
                const SizedBox(height: 16),
                Text('Error loading parents: ${parentSnapshot.error}'),
              ],
            ),
          );
        }

        final parents = parentSnapshot.data ?? [];

        return StreamBuilder<List<LeadModel>>(
          stream: leadProvider.allLeadsStream,
          builder: (context, leadSnapshot) {
            final allLeads = leadSnapshot.data ?? [];

            // Process parent cards with leads information
            final processedParents = parents.map((parent) {
              final parentLeads = allLeads.where((l) => l.parentId == parent.uid).toList();
              
              // Total Requests
              final totalRequests = parentLeads.length;
              
              // Active Requests
              final activeRequests = parentLeads.where((l) => 
                l.status != LeadStatus.converted && l.status != LeadStatus.closed
              ).toList();

              // Sort parent leads to get the latest one
              if (parentLeads.isNotEmpty) {
                parentLeads.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              }

              final latestLead = parentLeads.isNotEmpty ? parentLeads.first : null;

              return _ParentCardData(
                parent: parent,
                totalRequests: totalRequests,
                activeCount: activeRequests.length,
                latestClass: latestLead?.studentClass ?? 'N/A',
                latestArea: latestLead?.area ?? 'N/A',
                latestStatus: latestLead?.status,
                latestLeadDate: latestLead?.createdAt,
              );
            }).toList();

            // Filter
            var filteredParents = processedParents.where((data) {
              // Search query
              final nameMatch = data.parent.name.toLowerCase().contains(_searchQuery.toLowerCase());
              final phoneMatch = data.parent.phoneNumber.contains(_searchQuery);
              final classMatch = data.latestClass.toLowerCase().contains(_searchQuery.toLowerCase());
              final areaMatch = data.latestArea.toLowerCase().contains(_searchQuery.toLowerCase());
              
              final matchesSearch = nameMatch || phoneMatch || classMatch || areaMatch;

              // Area Filter
              final matchesArea = _selectedArea == null || data.latestArea == _selectedArea;

              // Class Filter
              final matchesClass = _selectedClass == null || data.latestClass == _selectedClass;

              return matchesSearch && matchesArea && matchesClass;
            }).toList();

            // Sort
            if (_sortBy == 'latest') {
              filteredParents.sort((a, b) {
                final dateA = a.latestLeadDate ?? DateTime.fromMillisecondsSinceEpoch(0);
                final dateB = b.latestLeadDate ?? DateTime.fromMillisecondsSinceEpoch(0);
                return dateB.compareTo(dateA);
              });
            } else if (_sortBy == 'oldest') {
              filteredParents.sort((a, b) {
                final dateA = a.latestLeadDate ?? DateTime.fromMillisecondsSinceEpoch(0);
                final dateB = b.latestLeadDate ?? DateTime.fromMillisecondsSinceEpoch(0);
                return dateA.compareTo(dateB);
              });
            } else if (_sortBy == 'name') {
              filteredParents.sort((a, b) => a.parent.name.toLowerCase().compareTo(b.parent.name.toLowerCase()));
            }

            // Get unique classes & areas for filters
            final areas = allLeads.map((l) => l.area).toSet().toList()..sort();
            final classes = allLeads.map((l) => l.studentClass).toSet().toList()..sort();

            return Column(
              children: [
                // Search & Filter Header
                _buildSearchAndFilterHeader(areas, classes),
                
                // List View
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      // Stream updates automatically, just wait for visual feedback
                      await Future.delayed(const Duration(milliseconds: 500));
                    },
                    child: filteredParents.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredParents.length,
                            itemBuilder: (context, index) {
                              final item = filteredParents[index];
                              return _buildParentCard(context, item, allLeads);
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

  Widget _buildSearchAndFilterHeader(List<String> areas, List<String> classes) {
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
              hintText: 'Search parent by name, phone, class, area...',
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
          
          // Filters Row
          Row(
            children: [
              // Area Filter
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedArea,
                  isExpanded: true,
                  hint: const Text('Filter Area', style: TextStyle(fontSize: 12)),
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: [
                    const DropdownMenuItem<String>(value: null, child: Text('All Areas', style: TextStyle(fontSize: 12))),
                    ...areas.map((a) => DropdownMenuItem<String>(value: a, child: Text(a, style: TextStyle(fontSize: 12)))),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedArea = val;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              
              // Class Filter
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedClass,
                  isExpanded: true,
                  hint: const Text('Class', style: TextStyle(fontSize: 12)),
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: [
                    const DropdownMenuItem<String>(value: null, child: Text('All Classes', style: TextStyle(fontSize: 12))),
                    ...classes.map((c) => DropdownMenuItem<String>(value: c, child: Text(c, style: TextStyle(fontSize: 12)))),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedClass = val;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              
              // Sort
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _sortBy,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: const [
                    DropdownMenuItem<String>(value: 'latest', child: Text('Latest', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem<String>(value: 'oldest', child: Text('Oldest', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem<String>(value: 'name', child: Text('Name A-Z', style: TextStyle(fontSize: 12))),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _sortBy = val ?? 'latest';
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
            const Icon(Icons.person_off_rounded, size: 64, color: AppColors.textLight),
            const SizedBox(height: 16),
            Text(
              'No Parents Found',
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try adjusting your filters or search query',
              style: TextStyle(color: AppColors.textLight),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParentCard(BuildContext context, _ParentCardData data, List<LeadModel> allLeads) {
    final theme = Theme.of(context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      elevation: 0,
      child: InkWell(
        onTap: () => _showParentDetailsDialog(context, data, allLeads),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Name & Status Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    data.parent.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (data.latestStatus != null) _buildStatusBadge(data.latestStatus!),
                ],
              ),
              const SizedBox(height: 8),

              // Details
              Row(
                children: [
                  const Icon(Icons.location_on_rounded, size: 14, color: AppColors.error),
                  const SizedBox(width: 4),
                  Text(
                    data.latestArea,
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: 16),
                  const Icon(Icons.school_rounded, size: 14, color: AppColors.primaryBlue),
                  const SizedBox(width: 4),
                  Text(
                    data.latestClass,
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Footer Metrics
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Requests: ${data.totalRequests}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                  ),
                  Text(
                    'Active Leads: ${data.activeCount}',
                    style: TextStyle(
                      fontSize: 13, 
                      fontWeight: FontWeight.bold, 
                      color: data.activeCount > 0 ? AppColors.warning : AppColors.textSecondary,
                    ),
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

  // Parent Details Dialog containing Activity Timeline
  void _showParentDetailsDialog(BuildContext context, _ParentCardData data, List<LeadModel> allLeads) {
    final leadProvider = context.read<LeadProvider>();
    final parentLeads = allLeads.where((l) => l.parentId == data.parent.uid).toList();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  data.parent.name,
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
                  // Contact Details Card
                  Card(
                    color: AppColors.border.withAlpha(30),
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.phone_rounded, size: 18, color: AppColors.primaryBlue),
                              const SizedBox(width: 8),
                              Text(
                                data.parent.phoneNumber,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on_rounded, size: 18, color: AppColors.error),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  data.parent.address.isNotEmpty ? data.parent.address : 'No Address Provided',
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // WhatsApp quick intro button
                  Center(
                    child: ContactButton(
                      phoneNumber: data.parent.phoneNumber,
                      message: 'Hello ${data.parent.name}, this is Eklavya Home Tuition platform. We noticed your requirements and are coordinating the teacher selection. Please let us know if you have any questions.',
                      role: 'parent',
                      icon: Icons.chat_rounded,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Parent Activity Timeline Section
                  Text(
                    'Parent Activity Timeline',
                    style: const TextStyle(fontFamily: 'Outfit', fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),

                  if (parentLeads.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.0),
                      child: Text('No requests posted yet', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textLight)),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: parentLeads.length,
                      itemBuilder: (context, index) {
                        final lead = parentLeads[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.only(left: 12),
                          decoration: const BoxDecoration(
                            border: Border(
                              left: BorderSide(color: AppColors.primaryBlue, width: 2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Class: ${lead.studentClass} (${lead.board})',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  _buildStatusBadge(lead.status),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Subjects: ${lead.subjects.join(", ")}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              Text(
                                'Area: ${lead.area} | Budget: Rs. ${lead.budget.toInt()}/month',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 6),
                              
                              // Stream Lead History for this specific lead
                              StreamBuilder<List<LeadHistoryModel>>(
                                stream: leadProvider.getLeadHistoryStream(lead.id),
                                builder: (context, historySnapshot) {
                                  final history = historySnapshot.data ?? [];
                                  if (history.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Recent History:',
                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                                        ),
                                        ...history.take(3).map((hist) {
                                          final formattedTime = _formatDateTime(hist.timestamp);
                                          return Padding(
                                            padding: const EdgeInsets.only(top: 4.0),
                                            child: Text(
                                              '• ${hist.action} by ${hist.performedBy} ($formattedTime)',
                                              style: const TextStyle(fontSize: 11, color: AppColors.textLight),
                                            ),
                                          );
                                        }),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        );
                      },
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
  }
}

// Data class to wrap parent details
class _ParentCardData {
  final ParentModel parent;
  final int totalRequests;
  final int activeCount;
  final String latestClass;
  final String latestArea;
  final LeadStatus? latestStatus;
  final DateTime? latestLeadDate;

  _ParentCardData({
    required this.parent,
    required this.totalRequests,
    required this.activeCount,
    required this.latestClass,
    required this.latestArea,
    this.latestStatus,
    this.latestLeadDate,
  });
}
