import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  UserModel? _userModel;
  bool _isLoading = true;
  String? _verificationId;
  bool _isOtpSent = false;
  String? _errorMessage;

  AuthProvider(this._authRepository) {
    _init();
  }

  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _userModel != null;
  bool get isOtpSent => _isOtpSent;
  String? get errorMessage => _errorMessage;
  String? get verificationId => _verificationId;

  void _init() {
    // Fallback safety timeout: if authStateChanges doesn't emit within 5 seconds,
    // we stop showing the splash screen and allow navigation, displaying a descriptive error.
    Future.delayed(const Duration(seconds: 5), () {
      if (_isLoading) {
        debugPrint("AUTH_PROVIDER WARNING: Initial authentication check timed out.");
        _isLoading = false;
        _errorMessage = "Firebase initialization timed out. Please check if Firebase is configured for this platform (Web requires Web configurations in firebase_options.dart) and check your internet connection.";
        notifyListeners();
      }
    });

    try {
      _authRepository.authStateChanges.listen((user) async {
        debugPrint("AUTH_PROVIDER: authStateChanges emitted user: ${user?.uid}");
        _isLoading = true;
        _errorMessage = null;
        notifyListeners();
        
        try {
          if (user != null) {
            debugPrint("AUTH_PROVIDER: Fetching user profile for ${user.uid} with 5s timeout...");
            _userModel = await _authRepository
                .getUserModelById(user.uid)
                .timeout(const Duration(seconds: 5));
            debugPrint("AUTH_PROVIDER: User profile fetch succeeded: ${_userModel?.role}");
          } else {
            debugPrint("AUTH_PROVIDER: User is null (not authenticated).");
            _userModel = null;
          }
        } catch (e, stackTrace) {
          debugPrint("AUTH_PROVIDER ERROR: Failed to fetch user profile: $e");
          debugPrint(stackTrace.toString());
          _userModel = null;
          _errorMessage = "Failed to load user profile: $e";
        } finally {
          _isLoading = false;
          debugPrint("AUTH_PROVIDER: Initialization finished. isLoading = false");
          notifyListeners();
        }
      }, onError: (error) {
        debugPrint("AUTH_PROVIDER ERROR: authStateChanges stream error: $error");
        _userModel = null;
        _isLoading = false;
        _errorMessage = "Auth stream error: $error";
        notifyListeners();
      });
    } catch (e) {
      debugPrint("AUTH_PROVIDER ERROR: Failed to listen to authStateChanges: $e");
      _userModel = null;
      _isLoading = false;
      _errorMessage = "Failed to listen to auth: $e";
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Admin login using Email/Password
  Future<bool> loginAdmin(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authRepository.signInWithEmailAndPassword(email, password);
      final user = _authRepository.currentUser;
      if (user != null) {
        final profile = await _authRepository.getUserModelById(user.uid);
        if (profile == null) {
          // Create user doc as admin if it doesn't exist
          await _authRepository.createUserProfile(
            uid: user.uid,
            role: 'admin',
            displayName: 'Admin User',
          );
          _userModel = await _authRepository.getUserModelById(user.uid);
        } else if (profile.role != 'admin') {
          await _authRepository.signOut();
          _errorMessage = 'Access denied. You are not an Admin.';
          _isLoading = false;
          notifyListeners();
          return false;
        }
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // OTP flow - Step 1: Send SMS
  Future<void> sendOtp(String phoneNumber) async {
    _isLoading = true;
    _errorMessage = null;
    _isOtpSent = false;
    _verificationId = null;
    notifyListeners();

    try {
      await _authRepository.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        onCodeSent: (verificationId, forceResendingToken) {
          _verificationId = verificationId;
          _isOtpSent = true;
          _isLoading = false;
          notifyListeners();
        },
        onVerificationFailed: (error) {
          _errorMessage = error.message ?? 'Verification failed';
          _isLoading = false;
          notifyListeners();
        },
        onVerificationCompleted: (credential) async {
          // Auto-resolution (often on physical Android devices)
          await _signInWithCredential(credential, null);
        },
        onCodeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // OTP flow - Step 2: Submit OTP and Register/Login
  Future<bool> verifyOtp(String smsCode, String selectedRole, {String? displayName}) async {
    if (_verificationId == null) {
      _errorMessage = 'Verification ID is missing. Send OTP first.';
      return false;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );
      return await _signInWithCredential(credential, selectedRole, displayName: displayName);
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Helper method to sign in and ensure Firestore profile exists
  Future<bool> _signInWithCredential(AuthCredential credential, String? role, {String? displayName}) async {
    try {
      final userCredential = await _authRepository.signInWithCredential(credential);
      final user = userCredential.user;
      if (user != null) {
        var profile = await _authRepository.getUserModelById(user.uid);
        if (profile == null && role != null) {
          await _authRepository.createUserProfile(
            uid: user.uid,
            role: role,
            displayName: displayName ?? 'User',
          );
          profile = await _authRepository.getUserModelById(user.uid);
        }
        _userModel = profile;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();
    await _authRepository.signOut();
    _userModel = null;
    _isOtpSent = false;
    _verificationId = null;
    _isLoading = false;
    notifyListeners();
  }
}
