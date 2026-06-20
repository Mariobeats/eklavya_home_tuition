import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/teacher_model.dart';

abstract class TeacherRepository {
  Future<TeacherModel?> getTeacherProfile(String uid);
  Future<void> saveTeacherProfile(TeacherModel teacher);
  Stream<List<TeacherModel>> getAllTeachers();
  Future<void> updateVerificationStatus(String uid, String status, String verifiedBy);
  Future<List<TeacherModel>> getMatchingTeachers({
    required List<String> subjects,
    required String area,
  });
}

class TeacherRepositoryImpl implements TeacherRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Future<TeacherModel?> getTeacherProfile(String uid) async {
    try {
      final doc = await _firestore.collection('teacher_profiles').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return TeacherModel.fromJson(doc.data()!);
      }
    } catch (e) {
      // Handle error
    }
    return null;
  }

  @override
  Future<void> saveTeacherProfile(TeacherModel teacher) async {
    await _firestore
        .collection('teacher_profiles')
        .doc(teacher.uid)
        .set(teacher.toJson(), SetOptions(merge: true));
  }

  @override
  Stream<List<TeacherModel>> getAllTeachers() {
    return _firestore.collection('teacher_profiles').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => TeacherModel.fromJson(doc.data())).toList();
    });
  }

  @override
  Future<void> updateVerificationStatus(String uid, String status, String verifiedBy) async {
    await _firestore
        .collection('teacher_profiles')
        .doc(uid)
        .update({
      'verificationStatus': status,
      'isVerified': status == 'Verified',
      'verifiedAt': FieldValue.serverTimestamp(),
      'verifiedBy': verifiedBy,
    });
  }

  @override
  Future<List<TeacherModel>> getMatchingTeachers({
    required List<String> subjects,
    required String area,
  }) async {
    try {
      final querySnapshot = await _firestore
          .collection('teacher_profiles')
          .where('selectedAreas', arrayContains: area)
          .get();

      final teachers = querySnapshot.docs
          .map((doc) => TeacherModel.fromJson(doc.data()))
          .toList();

      if (subjects.isEmpty) return teachers;

      return teachers.where((teacher) {
        final teacherSubs = teacher.subjects.map((s) => s.toLowerCase()).toSet();
        return subjects.any((sub) => teacherSubs.contains(sub.toLowerCase()));
      }).toList();
    } catch (e) {
      return [];
    }
  }
}
