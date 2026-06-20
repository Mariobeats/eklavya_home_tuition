import 'package:cloud_firestore/cloud_firestore.dart';

enum AssignmentStatus {
  assigned,
  interested,
  notInterested
}

extension AssignmentStatusExtension on AssignmentStatus {
  String get name {
    switch (this) {
      case AssignmentStatus.assigned:
        return 'assigned';
      case AssignmentStatus.interested:
        return 'interested';
      case AssignmentStatus.notInterested:
        return 'notInterested';
    }
  }

  static AssignmentStatus fromString(String status) {
    switch (status) {
      case 'assigned':
        return AssignmentStatus.assigned;
      case 'interested':
        return AssignmentStatus.interested;
      case 'notInterested':
        return AssignmentStatus.notInterested;
      default:
        return AssignmentStatus.assigned;
    }
  }
}

class AssignmentModel {
  final String id; // Typically structured as "${leadId}_${teacherId}"
  final String leadId;
  final String teacherId;
  final DateTime assignedAt;
  final AssignmentStatus status;

  AssignmentModel({
    required this.id,
    required this.leadId,
    required this.teacherId,
    required this.assignedAt,
    required this.status,
  });

  factory AssignmentModel.fromJson(Map<String, dynamic> json) {
    return AssignmentModel(
      id: json['id'] ?? '',
      leadId: json['leadId'] ?? '',
      teacherId: json['teacherId'] ?? '',
      assignedAt: _parseDateTime(json['assignedAt']),
      status: AssignmentStatusExtension.fromString(json['status'] ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'leadId': leadId,
      'teacherId': teacherId,
      'assignedAt': Timestamp.fromDate(assignedAt),
      'status': status.name,
    };
  }

  static DateTime _parseDateTime(dynamic val) {
    if (val is Timestamp) {
      return val.toDate();
    } else if (val is String) {
      return DateTime.tryParse(val) ?? DateTime.now();
    } else {
      return DateTime.now();
    }
  }

  AssignmentModel copyWith({
    String? id,
    String? leadId,
    String? teacherId,
    DateTime? assignedAt,
    AssignmentStatus? status,
  }) {
    return AssignmentModel(
      id: id ?? this.id,
      leadId: leadId ?? this.leadId,
      teacherId: teacherId ?? this.teacherId,
      assignedAt: assignedAt ?? this.assignedAt,
      status: status ?? this.status,
    );
  }
}
