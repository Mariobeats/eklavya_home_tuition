import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

abstract class AuthRepository {
  Stream<User?> get authStateChanges;
  User? get currentUser;
  Future<UserModel?> getCurrentUserModel();
  Future<UserModel?> getUserModelById(String uid);
  Future<void> signInWithEmailAndPassword(String email, String password);
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId, int? forceResendingToken) onCodeSent,
    required Function(FirebaseAuthException error) onVerificationFailed,
    required Function(PhoneAuthCredential credential) onVerificationCompleted,
    required Function(String verificationId) onCodeAutoRetrievalTimeout,
  });
  Future<UserCredential> signInWithCredential(AuthCredential credential);
  Future<void> createUserProfile({required String uid, required String role, required String displayName});
  Future<void> signOut();
}

class AuthRepositoryImpl implements AuthRepository {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Stream<User?> get authStateChanges {
    try {
      return _auth.authStateChanges();
    } catch (e) {
      debugPrint("ERROR getting authStateChanges stream: $e");
      return const Stream.empty();
    }
  }

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Future<UserModel?> getCurrentUserModel() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return getUserModelById(user.uid);
  }

  @override
  Future<UserModel?> getUserModelById(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromJson(doc.data()!);
      }
    } catch (e) {
      // Log error or handle
    }
    return null;
  }

  @override
  Future<void> signInWithEmailAndPassword(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId, int? forceResendingToken) onCodeSent,
    required Function(FirebaseAuthException error) onVerificationFailed,
    required Function(PhoneAuthCredential credential) onVerificationCompleted,
    required Function(String verificationId) onCodeAutoRetrievalTimeout,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: onVerificationCompleted,
      verificationFailed: onVerificationFailed,
      codeSent: onCodeSent,
      codeAutoRetrievalTimeout: onCodeAutoRetrievalTimeout,
      timeout: const Duration(seconds: 60),
    );
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    return await _auth.signInWithCredential(credential);
  }

  @override
  Future<void> createUserProfile({
    required String uid,
    required String role,
    required String displayName,
  }) async {
    final userModel = UserModel(
      uid: uid,
      role: role,
      createdAt: DateTime.now(),
      displayName: displayName,
      photoUrl: '',
    );
    await _firestore.collection('users').doc(uid).set(userModel.toJson());
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
