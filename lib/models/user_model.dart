import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String role; // 'parent' | 'teacher' | 'admin'
  final DateTime createdAt;
  final String displayName;
  final String photoUrl;

  UserModel({
    required this.uid,
    required this.role,
    required this.createdAt,
    required this.displayName,
    required this.photoUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] ?? '',
      role: json['role'] ?? 'parent',
      createdAt: _parseDateTime(json['createdAt']),
      displayName: json['displayName'] ?? '',
      photoUrl: json['photoUrl'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'displayName': displayName,
      'photoUrl': photoUrl,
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

  UserModel copyWith({
    String? uid,
    String? role,
    DateTime? createdAt,
    String? displayName,
    String? photoUrl,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}
