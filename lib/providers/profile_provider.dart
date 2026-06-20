import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/parent_model.dart';
import '../models/teacher_model.dart';
import '../repositories/parent_repository.dart';
import '../repositories/teacher_repository.dart';

class ProfileProvider extends ChangeNotifier {
  final ParentRepository parentRepository;
  final TeacherRepository teacherRepository;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  ParentModel? _parentProfile;
  TeacherModel? _teacherProfile;
  List<String> _areas = [];
  bool _isLoading = false;
  String? _errorMessage;

  ProfileProvider({
    required this.parentRepository,
    required this.teacherRepository,
  });

  ParentModel? get parentProfile => _parentProfile;
  TeacherModel? get teacherProfile => _teacherProfile;
  List<String> get areas => _areas;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Load Parent Profile
  Future<void> loadParentProfile(String uid) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _parentProfile = await parentRepository.getParentProfile(uid);
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Save/Update Parent Profile
  Future<bool> saveParentProfile(ParentModel parent) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await parentRepository.saveParentProfile(parent);
      _parentProfile = parent;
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

  // Load Teacher Profile
  Future<void> loadTeacherProfile(String uid) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _teacherProfile = await teacherRepository.getTeacherProfile(uid);
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Save/Update Teacher Profile
  Future<bool> saveTeacherProfile(TeacherModel teacher) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await teacherRepository.saveTeacherProfile(teacher);
      _teacherProfile = teacher;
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

  // Fetch Areas and seed if empty
  Future<void> fetchAreas() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final snapshot = await _firestore.collection('areas').get();
      if (snapshot.docs.isEmpty) {
        // Seed default Indore master areas
        final defaultAreas = [
          'Vijay Nagar',
          'Palasia',
          'Bhanwarkuan',
          'Scheme 78',
          'Rau',
          'Sudama Nagar'
        ];
        for (final area in defaultAreas) {
          await _firestore.collection('areas').doc(area).set({'name': area});
        }
        _areas = defaultAreas;
      } else {
        _areas = snapshot.docs.map((doc) => doc.data()['name'] as String).toList();
        _areas.sort();
      }
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Admin function: Update verification of teacher
  Future<void> updateTeacherVerification(String uid, String status, String verifiedBy) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await teacherRepository.updateVerificationStatus(uid, status, verifiedBy);
      if (_teacherProfile != null && _teacherProfile!.uid == uid) {
        _teacherProfile = _teacherProfile!.copyWith(
          verificationStatus: status,
          isVerified: status == 'Verified',
          verifiedBy: verifiedBy,
          verifiedAt: DateTime.now(),
        );
      }
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Admin function: Stream all parents
  Stream<List<ParentModel>> get allParentsStream => parentRepository.getAllParents();

  // Admin function: Stream all teachers
  Stream<List<TeacherModel>> get allTeachersStream => teacherRepository.getAllTeachers();

  // Admin function: Add a new area
  Future<bool> addArea(String name) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _firestore.collection('areas').doc(name).set({'name': name});
      await fetchAreas();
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

  // Admin function: Delete an area
  Future<bool> deleteArea(String name) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _firestore.collection('areas').doc(name).delete();
      await fetchAreas();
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
}
