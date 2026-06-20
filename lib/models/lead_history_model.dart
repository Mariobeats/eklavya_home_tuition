import 'package:cloud_firestore/cloud_firestore.dart';

class LeadHistoryModel {
  final String id;
  final String leadId;
  final String action;
  final String performedBy;
  final DateTime timestamp;

  LeadHistoryModel({
    required this.id,
    required this.leadId,
    required this.action,
    required this.performedBy,
    required this.timestamp,
  });

  factory LeadHistoryModel.fromJson(Map<String, dynamic> json) {
    return LeadHistoryModel(
      id: json['id'] ?? '',
      leadId: json['leadId'] ?? '',
      action: json['action'] ?? '',
      performedBy: json['performedBy'] ?? '',
      timestamp: _parseDateTime(json['timestamp']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'leadId': leadId,
      'action': action,
      'performedBy': performedBy,
      'timestamp': Timestamp.fromDate(timestamp),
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
}
