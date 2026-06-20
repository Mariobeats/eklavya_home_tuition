import '../../models/teacher_model.dart';
import '../../models/lead_model.dart';

class TeacherMatchResult {
  final TeacherModel teacher;
  final int score;
  final String explanation;

  TeacherMatchResult({
    required this.teacher,
    required this.score,
    required this.explanation,
  });
}

class TeacherMatchingService {
  static List<TeacherMatchResult> findMatchingTeachers({
    required LeadModel lead,
    required List<TeacherModel> allTeachers,
    required List<LeadModel> allLeads,
  }) {
    final List<TeacherMatchResult> results = [];

    // Filter out rejected teachers
    final activeTeachers = allTeachers.where((t) => t.verificationStatus != 'Rejected').toList();

    for (final teacher in activeTeachers) {
      int score = 0;
      final List<String> breakdown = [];

      // 1. Same Area Match (+1000)
      final hasAreaMatch = teacher.selectedAreas.contains(lead.area);
      if (hasAreaMatch) {
        score += 1000;
        breakdown.add('+1000 Area');
      } else {
        breakdown.add('+0 Area');
      }

      // 2. Subject Match (+100 each)
      final teacherSubjectsLower = teacher.subjects.map((s) => s.toLowerCase()).toSet();
      final leadSubjectsLower = lead.subjects.map((s) => s.toLowerCase()).toSet();
      final commonSubjects = teacherSubjectsLower.intersection(leadSubjectsLower);
      if (commonSubjects.isNotEmpty) {
        final subjectScore = commonSubjects.length * 100;
        score += subjectScore;
        breakdown.add('+$subjectScore Subjects (${commonSubjects.join(", ")})');
      } else {
        breakdown.add('+0 Subjects');
      }

      // 3. Class Match (+50)
      final hasClassMatch = teacher.classes.contains(lead.studentClass);
      if (hasClassMatch) {
        score += 50;
        breakdown.add('+50 Class');
      } else {
        breakdown.add('+0 Class');
      }

      // 4. Experience Match (+1 per year)
      score += teacher.experience;
      breakdown.add('+${teacher.experience} Exp');

      // 5. Active Leads Penalty (-5 per active lead)
      final activeLeadsCount = allLeads.where((l) {
        final isActive = l.status != LeadStatus.converted && l.status != LeadStatus.closed;
        final isAssigned = l.assignedTeacherIds.contains(teacher.uid);
        return isActive && isAssigned;
      }).length;
      if (activeLeadsCount > 0) {
        final penalty = activeLeadsCount * 5;
        score -= penalty;
        breakdown.add('-$penalty Active Leads ($activeLeadsCount assigned)');
      } else {
        breakdown.add('+0 Active Leads');
      }

      // 6. Verification Status (Verified +100, Pending 0)
      if (teacher.verificationStatus == 'Verified') {
        score += 100;
        breakdown.add('+100 Verified');
      } else {
        breakdown.add('+0 Pending');
      }

      results.add(
        TeacherMatchResult(
          teacher: teacher,
          score: score,
          explanation: breakdown.join(', '),
        ),
      );
    }

    // Sort by score descending
    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }
}
