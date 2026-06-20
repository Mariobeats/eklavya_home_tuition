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
import '../../models/parent_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';

class ParentProfileScreen extends StatefulWidget {
  final bool showAppBar; // Useful if embedded in a tab vs push route

  const ParentProfileScreen({
    super.key,
    this.showAppBar = true,
  });

  @override
  State<ParentProfileScreen> createState() => _ParentProfileScreenState();
}

class _ParentProfileScreenState extends State<ParentProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  
  File? _imageFile;
  String _profileImageUrl = '';
  bool _isLocalLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _loadProfileData() {
    final authProvider = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final uid = authProvider.userModel?.uid ?? '';
    
    // Attempt loading profile
    Future.microtask(() async {
      await profileProvider.loadParentProfile(uid);
      final parent = profileProvider.parentProfile;
      if (parent != null) {
        setState(() {
          _nameController.text = parent.name;
          _addressController.text = parent.address;
          _profileImageUrl = parent.profileImageUrl;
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

    setState(() => _isLocalLoading = true);

    final authProvider = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final uid = authProvider.userModel?.uid ?? '';

    try {
      String imageUrl = _profileImageUrl;
      
      // Upload new photo if picked
      if (_imageFile != null) {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('profiles')
            .child(uid)
            .child('profile.jpg');
            
        final uploadTask = await storageRef.putFile(_imageFile!);
        imageUrl = await uploadTask.ref.getDownloadURL();
      }

      final updatedParent = ParentModel(
        uid: uid,
        name: _nameController.text.trim(),
        phoneNumber: authProvider.userModel?.displayName ?? authProvider.userModel?.uid ?? '', // Use auth number
        address: _addressController.text.trim(),
        profileImageUrl: imageUrl,
      );

      final success = await profileProvider.saveParentProfile(updatedParent);
      
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profile updated successfully!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        if (!widget.showAppBar) {
          // Reset local picked state
          setState(() {
            _imageFile = null;
            _profileImageUrl = imageUrl;
          });
        } else {
          context.pop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving profile: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLocalLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
              
              // Profile Photo Avatar Picker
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
                              Icons.person_rounded,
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

              // Full Name Input
              CustomTextField(
                controller: _nameController,
                labelText: 'Full Name',
                hintText: 'Enter your full name',
                prefixIconData: Icons.person_outline_rounded,
                validator: (value) => Validators.validateRequired(value, 'Full Name'),
              ),
              const SizedBox(height: 20),

              // Phone Number Input (Read-only / Un-editable)
              TextFormField(
                initialValue: phone,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Registered Mobile Number',
                  prefixIcon: Icon(Icons.phone_iphone_rounded, color: AppColors.textLight),
                  fillColor: AppColors.divider, // Gray out read-only
                ),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),

              // Address Input
              CustomTextField(
                controller: _addressController,
                labelText: 'Home Address',
                hintText: 'Enter street, landmark, area address',
                prefixIconData: Icons.home_outlined,
                keyboardType: TextInputType.streetAddress,
                validator: (value) => Validators.validateRequired(value, 'Address'),
              ),
              const SizedBox(height: 40),

              // Save Button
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
            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 20),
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
