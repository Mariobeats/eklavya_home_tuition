import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/loading_overlay.dart';
import '../../core/utils/validators.dart';
import '../../models/lead_model.dart';
import '../../models/lead_secure_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/lead_provider.dart';

class CreateLeadScreen extends StatefulWidget {
  const CreateLeadScreen({super.key});

  @override
  State<CreateLeadScreen> createState() => _CreateLeadScreenState();
}

class _CreateLeadScreenState extends State<CreateLeadScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;

  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();

  // Form Field Controllers
  final _studentNameController = TextEditingController();
  final _studentClassController = TextEditingController();
  final _boardController = TextEditingController();
  final _budgetController = TextEditingController();
  final _timingController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  // Selections
  String _selectedGender = 'Any';
  String? _selectedArea;
  final List<String> _selectedSubjects = [];

  // Static list of popular subjects for selection chips
  final List<String> _availableSubjects = [
    'Mathematics',
    'Science',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'Social Science',
    'Hindi',
    'Computer Science',
  ];

  @override
  void initState() {
    super.initState();
    // Fetch areas from master list on mount
    Future.microtask(() {
      if (mounted) {
        context.read<ProfileProvider>().fetchAreas();
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _studentNameController.dispose();
    _studentClassController.dispose();
    _boardController.dispose();
    _budgetController.dispose();
    _timingController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _nextStep() {
    bool isValid = false;
    if (_currentStep == 0) {
      isValid = _step1Key.currentState!.validate();
    } else if (_currentStep == 1) {
      isValid = _selectedSubjects.isNotEmpty;
      if (!isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Please select at least one subject'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      isValid = _step2Key.currentState!.validate();
    }
    
    if (isValid && _currentStep < 2) {
      setState(() => _currentStep++);
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _submitRequest() async {
    if (!_step3Key.currentState!.validate()) return;
    if (_selectedArea == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select an Area'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final leadProvider = context.read<LeadProvider>();
    final parentId = authProvider.userModel?.uid ?? '';
    final leadId = DateTime.now().millisecondsSinceEpoch.toString();

    // Create the public lead metadata
    final lead = LeadModel(
      id: leadId,
      parentId: parentId,
      studentClass: _studentClassController.text.trim(),
      board: _boardController.text.trim(),
      subjects: _selectedSubjects,
      preferredTeacherGender: _selectedGender,
      budget: double.tryParse(_budgetController.text.trim()) ?? 0.0,
      preferredTiming: _timingController.text.trim(),
      area: _selectedArea!,
      assignedTeacherIds: [],
      status: LeadStatus.newLead,
      createdAt: DateTime.now(),
    );

    // Create the secure parent-contact details
    final secureDetails = LeadSecureModel(
      leadId: leadId,
      parentId: parentId,
      studentName: _studentNameController.text.trim(),
      address: _addressController.text.trim(),
      additionalNotes: _notesController.text.trim(),
    );

    final success = await leadProvider.createLead(lead, secureDetails);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Tuition requirement posted successfully!'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.go('/parent');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profileProvider = context.watch<ProfileProvider>();
    final leadProvider = context.watch<LeadProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Post Requirement',
          style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 20),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: LoadingOverlay(
        isLoading: leadProvider.isLoading,
        message: 'Submitting Tuition Requirement...',
        child: SafeArea(
          child: Column(
            children: [
              // Custom Step Progress bar
              _buildStepProgress(),
              
              // Form pages
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildStep1(theme),
                    _buildStep2(theme),
                    _buildStep3(theme, profileProvider.areas),
                  ],
                ),
              ),

              // Navigation Bottom Actions
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  children: [
                    if (_currentStep > 0) ...[
                      Expanded(
                        child: CustomButton(
                          text: 'Back',
                          isOutlined: true,
                          onPressed: _prevStep,
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                    Expanded(
                      child: CustomButton(
                        text: _currentStep == 2 ? 'Submit' : 'Continue',
                        onPressed: _currentStep == 2 ? _submitRequest : _nextStep,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepProgress() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Row(
        children: List.generate(3, (index) {
          final isDone = index < _currentStep;
          final isActive = index == _currentStep;
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isDone
                        ? AppColors.success
                        : isActive
                            ? AppColors.primaryBlue
                            : AppColors.border,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isDone
                        ? const Icon(Icons.check, color: Colors.white, size: 14)
                        : Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                if (index < 2)
                  Expanded(
                    child: Container(
                      height: 3,
                      color: isDone ? AppColors.success : AppColors.border,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStep1(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Form(
        key: _step1Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Text('Student Information', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Specify basic details of the student. Name remains private to teachers.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 32),
            
            // Student Name Input
            CustomTextField(
              controller: _studentNameController,
              labelText: 'Student Name',
              hintText: 'Enter student name',
              prefixIconData: Icons.person_outline_rounded,
              validator: (value) => Validators.validateRequired(value, 'Student Name'),
            ),
            const SizedBox(height: 20),
            
            // Student Class Input
            CustomTextField(
              controller: _studentClassController,
              labelText: 'Student Class',
              hintText: 'e.g. Class 10, Class 8',
              prefixIconData: Icons.school_outlined,
              validator: (value) => Validators.validateRequired(value, 'Student Class'),
            ),
            const SizedBox(height: 20),
            
            // Board Input
            CustomTextField(
              controller: _boardController,
              labelText: 'Education Board',
              hintText: 'e.g. CBSE, ICSE, State Board',
              prefixIconData: Icons.menu_book_outlined,
              validator: (value) => Validators.validateRequired(value, 'Education Board'),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Form(
        key: _step2Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Text('Tuition Details', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Select subjects and mention your estimated monthly budget.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 28),
            
            // Subjects Selection chips
            const Text(
              'Select Subjects (Tap to select)',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: _availableSubjects.map((subject) {
                final isSelected = _selectedSubjects.contains(subject);
                return FilterChip(
                  label: Text(subject),
                  selected: isSelected,
                  selectedColor: AppColors.lightBlue,
                  checkmarkColor: AppColors.primaryBlue,
                  labelStyle: TextStyle(
                    color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected ? AppColors.primaryBlue : AppColors.border,
                    ),
                  ),
                  onSelected: (bool selected) {
                    setState(() {
                      if (selected) {
                        _selectedSubjects.add(subject);
                      } else {
                        _selectedSubjects.remove(subject);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            
            // Budget Input
            CustomTextField(
              controller: _budgetController,
              labelText: 'Monthly Budget (Rs.)',
              hintText: 'e.g. 5000',
              keyboardType: TextInputType.number,
              prefixIconData: Icons.currency_rupee_rounded,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Budget is required';
                }
                if (double.tryParse(value) == null) {
                  return 'Enter a valid number';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            
            // Preferred Timing Input
            CustomTextField(
              controller: _timingController,
              labelText: 'Preferred Timing',
              hintText: 'e.g. Evening 5:00 PM - 7:00 PM',
              prefixIconData: Icons.access_time_rounded,
              validator: (value) => Validators.validateRequired(value, 'Preferred Timing'),
            ),
            const SizedBox(height: 28),
            
            // Preferred Gender selection
            const Text(
              'Preferred Teacher Gender',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            Row(
              children: ['Any', 'Male', 'Female'].map((gender) {
                final isSelected = _selectedGender == gender;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: ChoiceChip(
                      label: Container(
                        alignment: Alignment.center,
                        child: Text(gender),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.primaryBlue,
                      disabledColor: Colors.transparent,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      onSelected: (bool selected) {
                        if (selected) {
                          setState(() => _selectedGender = gender);
                        }
                      },
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep3(ThemeData theme, List<String> areasList) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Form(
        key: _step3Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Text('Location & Notes', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Select area and mention exact address. Address remains private to teachers.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 32),
            
            // Area Dropdown Button
            DropdownButtonFormField<String>(
              initialValue: _selectedArea,
              decoration: const InputDecoration(
                labelText: 'Select Area',
                prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.textSecondary),
              ),
              hint: const Text('Choose student area'),
              items: areasList.map((String area) {
                return DropdownMenuItem<String>(
                  value: area,
                  child: Text(area),
                );
              }).toList(),
              onChanged: (value) {
                setState(() => _selectedArea = value);
              },
              validator: (value) => value == null ? 'Please select an area' : null,
            ),
            const SizedBox(height: 20),
            
            // Address Input (Multi-line)
            CustomTextField(
              controller: _addressController,
              labelText: 'Full Address',
              hintText: 'Enter student house number, street, landmark',
              prefixIconData: Icons.home_outlined,
              keyboardType: TextInputType.streetAddress,
              validator: (value) => Validators.validateRequired(value, 'Full Address'),
            ),
            const SizedBox(height: 20),
            
            // Additional Notes Input (Multi-line)
            CustomTextField(
              controller: _notesController,
              labelText: 'Additional Notes (Optional)',
              hintText: 'Any special requirements or instructions',
              prefixIconData: Icons.edit_note_rounded,
              keyboardType: TextInputType.multiline,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
