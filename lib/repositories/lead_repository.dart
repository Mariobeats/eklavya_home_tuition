import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/lead_model.dart';
import '../models/lead_secure_model.dart';
import '../models/assignment_model.dart';
import '../models/lead_history_model.dart';
import '../models/lead_note_model.dart';
import '../models/notification_model.dart';
import '../models/admin_activity_log_model.dart';

abstract class LeadRepository {
  Future<void> createLead(LeadModel lead, LeadSecureModel secureDetails);
  Future<LeadModel?> getLead(String leadId);
  Future<LeadSecureModel?> getLeadSecureDetails(String leadId);
  Future<void> updateLeadStatus(String leadId, LeadStatus status);
  Future<void> assignTeachersToLead(String leadId, List<String> teacherIds);
  Future<void> archiveLead(String leadId);
  Stream<List<LeadModel>> getAllLeads();
  Stream<List<LeadModel>> getLeadsForParent(String parentId);
  Stream<List<LeadModel>> getLeadsForTeacher(String teacherId);
  
  // Assignment operations
  Future<void> updateAssignmentStatus(String leadId, String teacherId, AssignmentStatus status);
  Stream<List<AssignmentModel>> getAssignmentsForTeacher(String teacherId);
  Stream<List<AssignmentModel>> getAssignmentsForLead(String leadId);
  
  // Lead History operations
  Future<void> createHistoryRecord(String leadId, String action, String performedBy);
  Stream<List<LeadHistoryModel>> getHistoryForLead(String leadId);

  // Lead Notes CRUD
  Future<void> addLeadNote(LeadNoteModel note);
  Future<void> updateLeadNote(String noteId, String newText);
  Future<void> deleteLeadNote(String noteId);
  Stream<List<LeadNoteModel>> getLeadNotesStream(String leadId);

  // Admin Logs
  Future<void> logAdminActivity(String adminId, String adminName, String action, String details);
}

class LeadRepositoryImpl implements LeadRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Future<void> createLead(LeadModel lead, LeadSecureModel secureDetails) async {
    final batch = _firestore.batch();
    
    // Write public lead document
    final leadRef = _firestore.collection('leads').doc(lead.id);
    batch.set(leadRef, lead.toJson());

    // Write secure lead details document
    final secureRef = _firestore.collection('leads_secure').doc(lead.id);
    batch.set(secureRef, secureDetails.toJson());

    // Write lead history document
    final historyRef = _firestore.collection('lead_history').doc();
    final history = LeadHistoryModel(
      id: historyRef.id,
      leadId: lead.id,
      action: 'Lead Created',
      performedBy: 'Parent',
      timestamp: DateTime.now(),
    );
    batch.set(historyRef, history.toJson());

    await batch.commit();
  }

  @override
  Future<LeadModel?> getLead(String leadId) async {
    try {
      final doc = await _firestore.collection('leads').doc(leadId).get();
      if (doc.exists && doc.data() != null) {
        return LeadModel.fromJson(doc.data()!);
      }
    } catch (e) {
      // Handle error
    }
    return null;
  }

  @override
  Future<LeadSecureModel?> getLeadSecureDetails(String leadId) async {
    try {
      final doc = await _firestore.collection('leads_secure').doc(leadId).get();
      if (doc.exists && doc.data() != null) {
        return LeadSecureModel.fromJson(doc.data()!);
      }
    } catch (e) {
      // Handle error
    }
    return null;
  }

  @override
  Future<void> updateLeadStatus(String leadId, LeadStatus status) async {
    final batch = _firestore.batch();

    final leadRef = _firestore.collection('leads').doc(leadId);
    batch.update(leadRef, {'status': status.name});

    final historyRef = _firestore.collection('lead_history').doc();
    final history = LeadHistoryModel(
      id: historyRef.id,
      leadId: leadId,
      action: 'Lead Status: ${status.name}',
      performedBy: 'Admin',
      timestamp: DateTime.now(),
    );
    batch.set(historyRef, history.toJson());

    await batch.commit();
  }

  @override
  Future<void> assignTeachersToLead(String leadId, List<String> teacherIds) async {
    final leadDoc = await _firestore.collection('leads').doc(leadId).get();
    if (!leadDoc.exists || leadDoc.data() == null) return;
    
    final lead = LeadModel.fromJson(leadDoc.data()!);
    final batch = _firestore.batch();
    
    final leadRef = _firestore.collection('leads').doc(leadId);
    batch.update(leadRef, {
      'assignedTeacherIds': FieldValue.arrayUnion(teacherIds),
      'status': LeadStatus.assigned.name,
    });

    for (final teacherId in teacherIds) {
      final assignmentId = '${leadId}_$teacherId';
      final assignmentRef = _firestore.collection('assignments').doc(assignmentId);
      
      final assignment = AssignmentModel(
        id: assignmentId,
        leadId: leadId,
        teacherId: teacherId,
        assignedAt: DateTime.now(),
        status: AssignmentStatus.assigned,
      );
      batch.set(assignmentRef, assignment.toJson(), SetOptions(merge: true));

      // Create Notification for the teacher
      final notifRef = _firestore.collection('notifications').doc();
      final notification = NotificationModel(
        id: notifRef.id,
        userId: teacherId,
        title: 'New Lead Assigned',
        body: 'You have been assigned a new tuition request for Class ${lead.studentClass} in ${lead.area}.',
        createdAt: DateTime.now(),
      );
      batch.set(notifRef, notification.toJson());
    }

    final historyRef = _firestore.collection('lead_history').doc();
    final history = LeadHistoryModel(
      id: historyRef.id,
      leadId: leadId,
      action: 'Teacher Assigned',
      performedBy: 'Admin',
      timestamp: DateTime.now(),
    );
    batch.set(historyRef, history.toJson());

    await batch.commit();
  }

  @override
  Future<void> archiveLead(String leadId) async {
    final batch = _firestore.batch();
    
    final leadRef = _firestore.collection('leads').doc(leadId);
    batch.update(leadRef, {'isArchived': true});

    final historyRef = _firestore.collection('lead_history').doc();
    final history = LeadHistoryModel(
      id: historyRef.id,
      leadId: leadId,
      action: 'Lead Archived',
      performedBy: 'Admin',
      timestamp: DateTime.now(),
    );
    batch.set(historyRef, history.toJson());

    await batch.commit();
  }

  @override
  Stream<List<LeadModel>> getAllLeads() {
    return _firestore
        .collection('leads')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      // Backwards-compatible local filter for archived status
      return snapshot.docs
          .map((doc) => LeadModel.fromJson(doc.data()))
          .where((l) => !l.isArchived)
          .toList();
    });
  }

  @override
  Stream<List<LeadModel>> getLeadsForParent(String parentId) {
    return _firestore
        .collection('leads')
        .where('parentId', isEqualTo: parentId)
        .snapshots()
        .map((snapshot) {
      final leads = snapshot.docs
          .map((doc) => LeadModel.fromJson(doc.data()))
          .where((l) => !l.isArchived)
          .toList();
      leads.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return leads;
    });
  }



  @override
  Stream<List<LeadModel>> getLeadsForTeacher(String teacherId) {
    return _firestore
        .collection('leads')
        .where('assignedTeacherIds', arrayContains: teacherId)
        .snapshots()
        .map((snapshot) {
      final leads = snapshot.docs
          .map((doc) => LeadModel.fromJson(doc.data()))
          .where((l) => !l.isArchived)
          .toList();
      leads.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return leads;
    });
  }

  @override
  Future<void> updateAssignmentStatus(
    String leadId,
    String teacherId,
    AssignmentStatus status,
  ) async {
    final assignmentId = '${leadId}_$teacherId';
    final batch = _firestore.batch();

    final assignmentRef = _firestore.collection('assignments').doc(assignmentId);
    batch.update(assignmentRef, {'status': status.name});

    if (status == AssignmentStatus.interested) {
      final leadRef = _firestore.collection('leads').doc(leadId);
      batch.update(leadRef, {'status': LeadStatus.interested.name});
    }

    final historyRef = _firestore.collection('lead_history').doc();
    final history = LeadHistoryModel(
      id: historyRef.id,
      leadId: leadId,
      action: status == AssignmentStatus.interested ? 'Teacher Interested' : 'Teacher Rejected',
      performedBy: 'Teacher',
      timestamp: DateTime.now(),
    );
    batch.set(historyRef, history.toJson());

    await batch.commit();
  }

  @override
  Stream<List<AssignmentModel>> getAssignmentsForTeacher(String teacherId) {
    return _firestore
        .collection('assignments')
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) => AssignmentModel.fromJson(doc.data())).toList();
      list.sort((a, b) => b.assignedAt.compareTo(a.assignedAt));
      return list;
    });
  }

  @override
  Stream<List<AssignmentModel>> getAssignmentsForLead(String leadId) {
    return _firestore
        .collection('assignments')
        .where('leadId', isEqualTo: leadId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => AssignmentModel.fromJson(doc.data())).toList();
    });
  }

  @override
  Future<void> createHistoryRecord(String leadId, String action, String performedBy) async {
    final ref = _firestore.collection('lead_history').doc();
    final history = LeadHistoryModel(
      id: ref.id,
      leadId: leadId,
      action: action,
      performedBy: performedBy,
      timestamp: DateTime.now(),
    );
    await ref.set(history.toJson());
  }

  @override
  Stream<List<LeadHistoryModel>> getHistoryForLead(String leadId) {
    return _firestore
        .collection('lead_history')
        .where('leadId', isEqualTo: leadId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => LeadHistoryModel.fromJson(doc.data())).toList();
    });
  }

  // Lead Notes CRUD implementations
  @override
  Future<void> addLeadNote(LeadNoteModel note) async {
    await _firestore.collection('lead_notes').doc(note.id).set(note.toJson());
  }

  @override
  Future<void> updateLeadNote(String noteId, String newText) async {
    await _firestore.collection('lead_notes').doc(noteId).update({
      'note': newText,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteLeadNote(String noteId) async {
    await _firestore.collection('lead_notes').doc(noteId).delete();
  }

  @override
  Stream<List<LeadNoteModel>> getLeadNotesStream(String leadId) {
    return _firestore
        .collection('lead_notes')
        .where('leadId', isEqualTo: leadId)
        .snapshots()
        .map((snapshot) {
      final notes = snapshot.docs.map((doc) => LeadNoteModel.fromJson(doc.data())).toList();
      notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return notes;
    });
  }

  // Admin logs implementation
  @override
  Future<void> logAdminActivity(String adminId, String adminName, String action, String details) async {
    final ref = _firestore.collection('admin_activity_logs').doc();
    final log = AdminActivityLogModel(
      id: ref.id,
      adminId: adminId,
      adminName: adminName,
      action: action,
      timestamp: DateTime.now(),
      details: details,
    );
    await ref.set(log.toJson());
  }
}
