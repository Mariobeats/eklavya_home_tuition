import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/loading_overlay.dart';
import '../../core/utils/validators.dart';
import '../../models/teacher_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';

class TeacherProfileScreen extends StatefulWidget {
  final bool showAppBar;

  const TeacherProfileScreen({
    super.key,
    this.showAppBar = true,
  });

  @override
  State<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _qualificationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _feesController = TextEditingController();
  final _aboutController = TextEditingController();

  File? _imageFile;
  String _profileImageUrl = '';
  bool _isLocalLoading = false;

  // Selected values
  String _selectedMode = 'Both'; // 'Online' | 'Offline' | 'Both'
  final List<String> _selectedSubjects = [];
  final List<String> _selectedClasses = [];
  final List<String> _selectedAreas = [];

  // Static lists for selections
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

  final List<String> _availableClasses = [
    'Classes 1-5',
    'Classes 6-8',
    'Class 9',
    'Class 10',
    'Class 11',
    'Class 12',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _qualificationController.dispose();
    _experienceController.dispose();
    _feesController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  void _loadProfileData() {
    final authProvider = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final uid = authProvider.userModel?.uid ?? '';

    Future.microtask(() async {
      // Fetch areas list from Firestore
      await profileProvider.fetchAreas();
      
      // Load teacher profile
      await profileProvider.loadTeacherProfile(uid);
      final teacher = profileProvider.teacherProfile;
      if (teacher != null) {
        setState(() {
          _nameController.text = teacher.name;
          _qualificationController.text = teacher.qualification;
          _experienceController.text = teacher.experience.toString();
          _feesController.text = teacher.fees.toInt().toString();
          _aboutController.text = teacher.about;
          _profileImageUrl = teacher.profileImageUrl;
          _selectedMode = teacher.teachingMode;
          
          _selectedSubjects.clear();
          _selectedSubjects.addAll(teacher.subjects);
          
          _selectedClasses.clear();
          _selectedClasses.addAll(teacher.classes);
          
          _selectedAreas.clear();
          _selectedAreas.addAll(teacher.selectedAreas);
        });
      } else {
        // Pre-fill name from auth provider user model
        setState(() {
          _nameController.text = authProvider.userModel?.displayName ?? '';
        });
      }
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    try {
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedSubjects.isEmpty) {
      _showSnackbar('Please select at least one subject', AppColors.error);
      return;
    }
    if (_selectedClasses.isEmpty) {
      _showSnackbar('Please select at least one class category', AppColors.error);
      return;
    }
    if (_selectedAreas.isEmpty) {
      _showSnackbar('Please select at least one teaching area', AppColors.error);
      return;
    }

    setState(() => _isLocalLoading = true);

    final authProvider = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final uid = authProvider.userModel?.uid ?? '';

    try {
      String imageUrl = _profileImageUrl;
      
      if (_imageFile != null) {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('profiles')
            .child(uid)
            .child('profile.jpg');
            
        final uploadTask = await storageRef.putFile(_imageFile!);
        imageUrl = await uploadTask.ref.getDownloadURL();
      }

      final updatedTeacher = TeacherModel(
        uid: uid,
        name: _nameController.text.trim(),
        phoneNumber: authProvider.userModel?.displayName ?? authProvider.userModel?.uid ?? '',
        qualification: _qualificationController.text.trim(),
        experience: int.tryParse(_experienceController.text.trim()) ?? 0,
        fees: double.tryParse(_feesController.text.trim()) ?? 0.0,
        teachingMode: _selectedMode,
        subjects: _selectedSubjects,
        classes: _selectedClasses,
        selectedAreas: _selectedAreas,
        profileImageUrl: imageUrl,
        about: _aboutController.text.trim(),
        isVerified: profileProvider.teacherProfile?.isVerified ?? false, // Keep previous verification status
      );

      final success = await profileProvider.saveTeacherProfile(updatedTeacher);
      
      if (success && mounted) {
        _showSnackbar('Profile saved successfully!', AppColors.success);
        if (!widget.showAppBar) {
          setState(() {
            _imageFile = null;
            _profileImageUrl = imageUrl;
          });
        } else {
          context.pop();
        }
      }
    } catch (e) {
      _showSnackbar('Error saving profile: $e', AppColors.error);
    } finally {
      if (mounted) setState(() => _isLocalLoading = false);
    }
  }

  void _showSnackbar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profileProvider = context.watch<ProfileProvider>();
    final authProvider = context.watch<AuthProvider>();
    final phone = authProvider.userModel?.displayName ?? 'Not Available';

    final body = LoadingOverlay(
      isLoading: profileProvider.isLoading || _isLocalLoading,
      message: 'Saving Profile Updates...',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              
              // Profile Photo Selector
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 64,
                      backgroundColor: AppColors.lightBlue,
                      backgroundImage: _imageFile != null
                          ? FileImage(_imageFile!) as ImageProvider
                          : _profileImageUrl.isNotEmpty
                              ? NetworkImage(_profileImageUrl) as ImageProvider
                              : null,
                      child: _imageFile == null && _profileImageUrl.isEmpty
                          ? const Icon(
                              Icons.face_retouching_natural_rounded,
                              size: 64,
                              color: AppColors.primaryBlue,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primaryBlue,
                        child: IconButton(
                          icon: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 18),
                          onPressed: _pickImage,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              Text('Personal Details', style: theme.textTheme.titleMedium),
              const Divider(height: 24),

              // Full Name
              CustomTextField(
                controller: _nameController,
                labelText: 'Full Name',
                hintText: 'Enter your full name',
                prefixIconData: Icons.person_outline_rounded,
                validator: (value) => Validators.validateRequired(value, 'Full Name'),
              ),
              const SizedBox(height: 20),

              // Phone Number (Disabled)
              TextFormField(
                initialValue: phone,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Registered Mobile Number',
                  prefixIcon: Icon(Icons.phone_iphone_rounded, color: AppColors.textLight),
                  fillColor: AppColors.divider,
                ),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),

              // Qualification
              CustomTextField(
                controller: _qualificationController,
                labelText: 'Highest Qualification',
                hintText: 'e.g. B.Sc. Mathematics, B.Tech, M.A.',
                prefixIconData: Icons.history_edu_rounded,
                validator: (value) => Validators.validateRequired(value, 'Qualification'),
              ),
              const SizedBox(height: 20),

              // Experience
              CustomTextField(
                controller: _experienceController,
                labelText: 'Experience (Years)',
                hintText: 'e.g. 5',
                keyboardType: TextInputType.number,
                prefixIconData: Icons.trending_up_rounded,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Experience is required';
                  if (int.tryParse(value) == null) return 'Enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Monthly Fees
              CustomTextField(
                controller: _feesController,
                labelText: 'Estimated Monthly Fees (Rs.)',
                hintText: 'e.g. 3000',
                keyboardType: TextInputType.number,
                prefixIconData: Icons.currency_rupee_rounded,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Monthly fees are required';
                  if (double.tryParse(value) == null) return 'Enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 32),

              Text('Preferences', style: theme.textTheme.titleMedium),
              const Divider(height: 24),

              // Teaching Mode
              const Text('Teaching Mode', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              Row(
                children: ['Online', 'Offline', 'Both'].map((mode) {
                  final isSelected = _selectedMode == mode;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: ChoiceChip(
                        label: Container(
                          alignment: Alignment.center,
                          child: Text(mode),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primaryBlue,
                        disabledColor: Colors.transparent,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.textSecondary,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        onSelected: (bool selected) {
                          if (selected) {
                            setState(() => _selectedMode = mode);
                          }
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),

              // Subjects Choicechips
              const Text('Subjects Covered', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: _availableSubjects.map((sub) {
                  final isSelected = _selectedSubjects.contains(sub);
                  return FilterChip(
                    label: Text(sub),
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
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedSubjects.add(sub);
                        } else {
                          _selectedSubjects.remove(sub);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),

              // Classes Choicechips
              const Text('Classes Covered', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: _availableClasses.map((cat) {
                  final isSelected = _selectedClasses.contains(cat);
                  return FilterChip(
                    label: Text(cat),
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
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedClasses.add(cat);
                        } else {
                          _selectedClasses.remove(cat);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),

              // Areas Choicechips
              const Text('Available Areas (Locations Covered)', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: profileProvider.areas.map((area) {
                  final isSelected = _selectedAreas.contains(area);
                  return FilterChip(
                    label: Text(area),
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
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedAreas.add(area);
                        } else {
                          _selectedAreas.remove(area);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),

              Text('Bio & Notes', style: theme.textTheme.titleMedium),
              const Divider(height: 24),

              // About yourself
              CustomTextField(
                controller: _aboutController,
                labelText: 'About Yourself',
                hintText: 'Introduce yourself, describe your teaching methods, previous results etc.',
                prefixIconData: Icons.edit_note_rounded,
                keyboardType: TextInputType.multiline,
                validator: (value) => Validators.validateRequired(value, 'About Yourself'),
              ),
              const SizedBox(height: 40),

              // Save button
              CustomButton(
                text: 'Save Profile',
                onPressed: _saveProfile,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );

    if (widget.showAppBar) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Edit Profile',
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => context.pop(),
          ),
        ),
        body: body,
      );
    }

    return body;
  }
}
