import 'package:flutter_test/flutter_test.dart';
import 'package:eklavya_home_tuition/core/services/teacher_matching_service.dart';
import 'package:eklavya_home_tuition/models/lead_model.dart';
import 'package:eklavya_home_tuition/models/teacher_model.dart';

void main() {
  group('TeacherMatchingService Tests', () {
    final now = DateTime.now();

    final testLead = LeadModel(
      id: 'lead_1',
      parentId: 'parent_1',
      studentClass: '10th',
      board: 'CBSE',
      subjects: ['Mathematics', 'Science'],
      preferredTeacherGender: 'Any',
      budget: 5000,
      preferredTiming: 'Evening',
      area: 'Vijay Nagar',
      assignedTeacherIds: [],
      status: LeadStatus.newLead,
      createdAt: now,
    );

    final verifiedTeacher = TeacherModel(
      uid: 'teacher_verified',
      name: 'Verified Teacher',
      phoneNumber: '9876543210',
      qualification: 'M.Sc. Maths',
      experience: 5,
      fees: 4000,
      teachingMode: 'Offline',
      subjects: ['Mathematics'],
      classes: ['10th'],
      selectedAreas: ['Vijay Nagar'],
      profileImageUrl: '',
      about: '',
      isVerified: true,
      verificationStatus: 'Verified',
    );

    final pendingTeacher = TeacherModel(
      uid: 'teacher_pending',
      name: 'Pending Teacher',
      phoneNumber: '9876543211',
      qualification: 'B.Sc.',
      experience: 2,
      fees: 3500,
      teachingMode: 'Offline',
      subjects: ['Science'],
      classes: ['9th'],
      selectedAreas: ['Palasia'],
      profileImageUrl: '',
      about: '',
      isVerified: false,
      verificationStatus: 'Pending',
    );

    final rejectedTeacher = TeacherModel(
      uid: 'teacher_rejected',
      name: 'Rejected Teacher',
      phoneNumber: '9876543212',
      qualification: 'B.A.',
      experience: 1,
      fees: 3000,
      teachingMode: 'Offline',
      subjects: ['Mathematics'],
      classes: ['10th'],
      selectedAreas: ['Vijay Nagar'],
      profileImageUrl: '',
      about: '',
      isVerified: false,
      verificationStatus: 'Rejected',
    );

    test('Should calculate matching scores correctly and filter out rejected teachers', () {
      final teachers = [verifiedTeacher, pendingTeacher, rejectedTeacher];
      
      final results = TeacherMatchingService.findMatchingTeachers(
        lead: testLead,
        allTeachers: teachers,
        allLeads: [],
      );

      // Should filter out the rejected teacher (size should be 2, not 3)
      expect(results.length, 2);

      // The highest score should be the verified teacher ( Vijay Nagar match, Math match, 10th class match)
      final bestMatch = results.firstWhere((r) => r.teacher.uid == 'teacher_verified');
      
      // Verified teacher score calculation:
      // Area match (Vijay Nagar): +1000
      // Subject match (Mathematics): +100
      // Class match (10th): +50
      // Experience: +5
      // Active leads: 0
      // Verification: +100
      // Total = 1000 + 100 + 50 + 5 + 100 = 1255
      expect(bestMatch.score, 1255);
      expect(bestMatch.explanation, contains('+1000 Area'));
      expect(bestMatch.explanation, contains('+100 Subjects'));
      expect(bestMatch.explanation, contains('+50 Class'));
      expect(bestMatch.explanation, contains('+5 Exp'));
      expect(bestMatch.explanation, contains('+100 Verified'));

      // Pending teacher score calculation:
      // Area match (Palasia vs Vijay Nagar): +0
      // Subject match (Science): +100
      // Class match (9th vs 10th): +0
      // Experience: +2
      // Active leads: 0
      // Verification (Pending): +0
      // Total = 0 + 100 + 0 + 2 + 0 = 102
      final pendingMatch = results.firstWhere((r) => r.teacher.uid == 'teacher_pending');
      expect(pendingMatch.score, 102);
    });

    test('Should penalize active lead count correctly', () {
      final results = TeacherMatchingService.findMatchingTeachers(
        lead: testLead,
        allTeachers: [verifiedTeacher],
        // Mock lead where the teacher is already assigned and active
        allLeads: [
          testLead.copyWith(id: 'active_lead_1', assignedTeacherIds: ['teacher_verified'], status: LeadStatus.assigned)
        ],
      );

      final match = results.first;
      
      // Penalty: -5 * 1 active lead = -5
      // Total score: 1255 - 5 = 1250
      expect(match.score, 1250);
      expect(match.explanation, contains('-5 Active Leads'));
    });
  });
}
