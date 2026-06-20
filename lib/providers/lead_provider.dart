import 'package:flutter/material.dart';
import '../models/lead_model.dart';
import '../models/lead_secure_model.dart';
import '../models/assignment_model.dart';
import '../models/lead_history_model.dart';
import '../models/lead_note_model.dart';
import '../repositories/lead_repository.dart';

class LeadProvider extends ChangeNotifier {
  final LeadRepository leadRepository;
  bool _isLoading = false;
  String? _errorMessage;

  LeadProvider({required this.leadRepository});

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Create Tuition Request (Lead)
  Future<bool> createLead(LeadModel lead, LeadSecureModel secureDetails) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await leadRepository.createLead(lead, secureDetails);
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

  // Update Lead Status (Admin action)
  Future<bool> updateLeadStatus(String leadId, LeadStatus status) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await leadRepository.updateLeadStatus(leadId, status);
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

  // Assign multiple teachers to one lead (Admin action with validation checks)
  Future<bool> assignTeachersToLead(String leadId, List<String> teacherIds, {required LeadModel currentLead}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      // 1. Duplicate Protection
      for (final teacherId in teacherIds) {
        if (currentLead.assignedTeacherIds.contains(teacherId)) {
          throw Exception('Teacher already assigned.');
        }
      }

      // 2. Assignment Limit Check (Max 10)
      if (currentLead.assignedTeacherIds.length + teacherIds.length > 10) {
        throw Exception('Limit Exceeded: Max 10 teachers per lead.');
      }

      await leadRepository.assignTeachersToLead(leadId, teacherIds);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Archive a Lead (Admin action replacing deletion)
  Future<bool> archiveLead(String leadId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await leadRepository.archiveLead(leadId);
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

  // Update assignment interest (Teacher action)
  Future<bool> updateAssignmentStatus(
    String leadId,
    String teacherId,
    AssignmentStatus status,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await leadRepository.updateAssignmentStatus(leadId, teacherId, status);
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

  // Fetch individual lead
  Future<LeadModel?> getLead(String leadId) async {
    try {
      return await leadRepository.getLead(leadId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  // Fetch secure details of lead (Parent and Admin access only)
  Future<LeadSecureModel?> getLeadSecureDetails(String leadId) async {
    try {
      return await leadRepository.getLeadSecureDetails(leadId);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  // Lead Notes CRUD
  Future<bool> addLeadNote(LeadNoteModel note) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await leadRepository.addLeadNote(note);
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

  Future<bool> updateLeadNote(String noteId, String newText) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await leadRepository.updateLeadNote(noteId, newText);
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

  Future<bool> deleteLeadNote(String noteId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await leadRepository.deleteLeadNote(noteId);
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

  Stream<List<LeadNoteModel>> getLeadNotesStream(String leadId) =>
      leadRepository.getLeadNotesStream(leadId);

  // Admin Logs
  Future<void> logAdminActivity(String adminId, String adminName, String action, String details) async {
    try {
      await leadRepository.logAdminActivity(adminId, adminName, action, details);
    } catch (e) {
      // Fail silently for logger
    }
  }

  // Real-time streams:
  
  // 1. Admin: View all leads
  Stream<List<LeadModel>> get allLeadsStream => leadRepository.getAllLeads();

  // 2. Parent: View own leads
  Stream<List<LeadModel>> getParentLeadsStream(String parentId) =>
      leadRepository.getLeadsForParent(parentId);

  // 3. Teacher: View assigned leads
  Stream<List<LeadModel>> getTeacherLeadsStream(String teacherId) =>
      leadRepository.getLeadsForTeacher(teacherId);

  // 4. Assignments for a specific lead (Admin view details)
  Stream<List<AssignmentModel>> getLeadAssignmentsStream(String leadId) =>
      leadRepository.getAssignmentsForLead(leadId);

  // 5. Assignments for a specific teacher (Teacher view)
  Stream<List<AssignmentModel>> getTeacherAssignmentsStream(String teacherId) =>
      leadRepository.getAssignmentsForTeacher(teacherId);

  // 6. Lead History stream (Admin view timeline)
  Stream<List<LeadHistoryModel>> getLeadHistoryStream(String leadId) =>
      leadRepository.getHistoryForLead(leadId);

  // 7. Manual history log
  Future<void> logLeadHistory(String leadId, String action, String performedBy) async {
    try {
      await leadRepository.createHistoryRecord(leadId, action, performedBy);
    } catch (e) {
      // Handle error
    }
  }
}
