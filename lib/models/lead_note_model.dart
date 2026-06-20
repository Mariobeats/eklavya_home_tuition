import 'package:cloud_firestore/cloud_firestore.dart';

class LeadNoteModel {
  final String id;
  final String leadId;
  final String adminId;
  final String adminName;
  final String note;
  final DateTime createdAt;
  final DateTime? editedAt;

  LeadNoteModel({
    required this.id,
    required this.leadId,
    required this.adminId,
    required this.adminName,
    required this.note,
    required this.createdAt,
    this.editedAt,
  });

  factory LeadNoteModel.fromJson(Map<String, dynamic> json) {
    return LeadNoteModel(
      id: json['id'] ?? '',
      leadId: json['leadId'] ?? '',
      adminId: json['adminId'] ?? '',
      adminName: json['adminName'] ?? '',
      note: json['note'] ?? '',
      createdAt: _parseDateTime(json['createdAt']),
      editedAt: json['editedAt'] != null ? _parseDateTime(json['editedAt']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'leadId': leadId,
      'adminId': adminId,
      'adminName': adminName,
      'note': note,
      'createdAt': Timestamp.fromDate(createdAt),
      'editedAt': editedAt != null ? Timestamp.fromDate(editedAt!) : null,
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

  LeadNoteModel copyWith({
    String? id,
    String? leadId,
    String? adminId,
    String? adminName,
    String? note,
    DateTime? createdAt,
    DateTime? editedAt,
  }) {
    return LeadNoteModel(
      id: id ?? this.id,
      leadId: leadId ?? this.leadId,
      adminId: adminId ?? this.adminId,
      adminName: adminName ?? this.adminName,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      editedAt: editedAt ?? this.editedAt,
    );
  }
}
