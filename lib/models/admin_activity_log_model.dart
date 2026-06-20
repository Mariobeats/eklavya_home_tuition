import 'package:cloud_firestore/cloud_firestore.dart';

class AdminActivityLogModel {
  final String id;
  final String adminId;
  final String adminName;
  final String action;
  final DateTime timestamp;
  final String details;

  AdminActivityLogModel({
    required this.id,
    required this.adminId,
    required this.adminName,
    required this.action,
    required this.timestamp,
    required this.details,
  });

  factory AdminActivityLogModel.fromJson(Map<String, dynamic> json) {
    return AdminActivityLogModel(
      id: json['id'] ?? '',
      adminId: json['adminId'] ?? '',
      adminName: json['adminName'] ?? '',
      action: json['action'] ?? '',
      timestamp: _parseDateTime(json['timestamp']),
      details: json['details'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'adminId': adminId,
      'adminName': adminName,
      'action': action,
      'timestamp': Timestamp.fromDate(timestamp),
      'details': details,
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
