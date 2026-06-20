import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/loading_overlay.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  final String role; // 'parent' | 'teacher' | 'admin'

  const LoginScreen({
    super.key,
    required this.role,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  late AuthProvider _authProvider;

  @override
  void initState() {
    super.initState();
    _authProvider = Provider.of<AuthProvider>(context, listen: false);
    _authProvider.addListener(_authListener);
  }

  @override
  void dispose() {
    _authProvider.removeListener(_authListener);
    _phoneController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _authListener() {
    if (mounted && _authProvider.isOtpSent && GoRouterState.of(context).matchedLocation.startsWith('/login')) {
      // Navigate to OTP Verification screen and pass details
      context.push('/otp', extra: {
        'phoneNumber': '+91${_phoneController.text.trim()}',
        'role': widget.role,
        'name': _nameController.text.trim().isEmpty ? 'User' : _nameController.text.trim(),
      });
    }

    if (mounted && _authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_authProvider.errorMessage!),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      _authProvider.clearError();
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    if (widget.role == 'admin') {
      // Admin Email + Password login
      final success = await _authProvider.loginAdmin(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Admin logged in successfully!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      // Parent / Teacher OTP verification initialization
      final phone = '+91${_phoneController.text.trim()}';
      await _authProvider.sendOtp(phone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPhoneLogin = widget.role != 'admin';
    final watchAuth = context.watch<AuthProvider>();

    // Role Specific Styling details
    final String titleText = widget.role == 'parent'
        ? 'Parent Portal'
        : widget.role == 'teacher'
            ? 'Teacher Portal'
            : 'Administrator Portal';

    final IconData titleIcon = widget.role == 'parent'
        ? Icons.face_retouching_natural_outlined
        : widget.role == 'teacher'
            ? Icons.workspace_premium_outlined
            : Icons.lock_person_outlined;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary),
          onPressed: () {
            // Reset OTP status if they go back
            watchAuth.signOut();
            context.pop();
          },
        ),
      ),
      body: LoadingOverlay(
        isLoading: watchAuth.isLoading,
        message: isPhoneLogin ? 'Sending Verification SMS...' : 'Logging in...',
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  
                  // Role Badge Icon
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        titleIcon,
                        color: AppColors.primaryBlue,
                        size: 44,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Title Header
                  Text(
                    titleText,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isPhoneLogin
                        ? 'Enter your mobile number to receive a secure OTP code.'
                        : 'Enter admin email and password credentials.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Dynamic Fields
                  if (isPhoneLogin) ...[
                    // Full Name Input (required for profile creation on first sign up)
                    CustomTextField(
                      controller: _nameController,
                      labelText: 'Full Name',
                      hintText: 'Enter your full name',
                      prefixIconData: Icons.person_outline_rounded,
                      validator: (value) => Validators.validateRequired(value, 'Name'),
                    ),
                    const SizedBox(height: 20),
                    
                    // Phone Number Input
                    CustomTextField(
                      controller: _phoneController,
                      labelText: 'Mobile Number',
                      hintText: '10-digit mobile number',
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      prefixIcon: Container(
                        padding: const EdgeInsets.only(left: 16, right: 8, top: 14),
                        child: Text(
                          '+91 ',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      validator: Validators.validatePhone,
                    ),
                  ] else ...[
                    // Admin Email
                    CustomTextField(
                      controller: _emailController,
                      labelText: 'Email Address',
                      hintText: 'admin@eklavya.com',
                      keyboardType: TextInputType.emailAddress,
                      prefixIconData: Icons.email_outlined,
                      validator: Validators.validateEmail,
                    ),
                    const SizedBox(height: 20),
                    
                    // Admin Password
                    CustomTextField(
                      controller: _passwordController,
                      labelText: 'Password',
                      hintText: 'Enter security password',
                      isPassword: true,
                      prefixIconData: Icons.lock_outline_rounded,
                      validator: Validators.validatePassword,
                    ),
                  ],

                  const SizedBox(height: 40),

                  // Submit Button
                  CustomButton(
                    text: isPhoneLogin ? 'Send OTP Code' : 'Login Securely',
                    onPressed: _handleLogin,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
