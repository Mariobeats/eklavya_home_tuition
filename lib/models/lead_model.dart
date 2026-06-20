import 'package:cloud_firestore/cloud_firestore.dart';

enum LeadStatus {
  newLead,
  assigned,
  interested,
  contacted,
  demoScheduled,
  converted,
  closed
}

extension LeadStatusExtension on LeadStatus {
  String get name {
    switch (this) {
      case LeadStatus.newLead:
        return 'newLead';
      case LeadStatus.assigned:
        return 'assigned';
      case LeadStatus.interested:
        return 'interested';
      case LeadStatus.contacted:
        return 'contacted';
      case LeadStatus.demoScheduled:
        return 'demoScheduled';
      case LeadStatus.converted:
        return 'converted';
      case LeadStatus.closed:
        return 'closed';
    }
  }

  static LeadStatus fromString(String status) {
    switch (status) {
      case 'newLead':
        return LeadStatus.newLead;
      case 'assigned':
        return LeadStatus.assigned;
      case 'interested':
        return LeadStatus.interested;
      case 'contacted':
        return LeadStatus.contacted;
      case 'demoScheduled':
        return LeadStatus.demoScheduled;
      case 'converted':
        return LeadStatus.converted;
      case 'closed':
        return LeadStatus.closed;
      default:
        return LeadStatus.newLead;
    }
  }
}

class LeadModel {
  final String id;
  final String parentId;
  final String studentClass;
  final String board; // e.g. CBSE, ICSE, MP Board
  final List<String> subjects;
  final String preferredTeacherGender; // 'Male' | 'Female' | 'Any'
  final double budget;
  final String preferredTiming;
  final String area;
  final List<String> assignedTeacherIds;
  final LeadStatus status;
  final DateTime createdAt;
  final bool isArchived;

  LeadModel({
    required this.id,
    required this.parentId,
    required this.studentClass,
    required this.board,
    required this.subjects,
    required this.preferredTeacherGender,
    required this.budget,
    required this.preferredTiming,
    required this.area,
    required this.assignedTeacherIds,
    required this.status,
    required this.createdAt,
    this.isArchived = false,
  });

  factory LeadModel.fromJson(Map<String, dynamic> json) {
    return LeadModel(
      id: json['id'] ?? '',
      parentId: json['parentId'] ?? '',
      studentClass: json['studentClass'] ?? '',
      board: json['board'] ?? '',
      subjects: List<String>.from(json['subjects'] ?? []),
      preferredTeacherGender: json['preferredTeacherGender'] ?? 'Any',
      budget: _parseDouble(json['budget']),
      preferredTiming: json['preferredTiming'] ?? '',
      area: json['area'] ?? '',
      assignedTeacherIds: List<String>.from(json['assignedTeacherIds'] ?? []),
      status: LeadStatusExtension.fromString(json['status'] ?? ''),
      createdAt: _parseDateTime(json['createdAt']),
      isArchived: json['isArchived'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'parentId': parentId,
      'studentClass': studentClass,
      'board': board,
      'subjects': subjects,
      'preferredTeacherGender': preferredTeacherGender,
      'budget': budget,
      'preferredTiming': preferredTiming,
      'area': area,
      'assignedTeacherIds': assignedTeacherIds,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'isArchived': isArchived,
    };
  }

  static double _parseDouble(dynamic val) {
    if (val is double) return val;
    if (val is int) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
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

  LeadModel copyWith({
    String? id,
    String? parentId,
    String? studentClass,
    String? board,
    List<String>? subjects,
    String? preferredTeacherGender,
    double? budget,
    String? preferredTiming,
    String? area,
    List<String>? assignedTeacherIds,
    LeadStatus? status,
    DateTime? createdAt,
    bool? isArchived,
  }) {
    return LeadModel(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      studentClass: studentClass ?? this.studentClass,
      board: board ?? this.board,
      subjects: subjects ?? this.subjects,
      preferredTeacherGender: preferredTeacherGender ?? this.preferredTeacherGender,
      budget: budget ?? this.budget,
      preferredTiming: preferredTiming ?? this.preferredTiming,
      area: area ?? this.area,
      assignedTeacherIds: assignedTeacherIds ?? this.assignedTeacherIds,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
