import 'package:cloud_firestore/cloud_firestore.dart';

class TeacherModel {
  final String uid;
  final String name;
  final String phoneNumber;
  final String qualification;
  final int experience; // Years of experience
  final double fees; // Monthly/Hourly fees
  final String teachingMode; // 'Online' | 'Offline' | 'Both'
  final List<String> subjects;
  final List<String> classes;
  final List<String> selectedAreas;
  final String profileImageUrl;
  final String about;
  final bool isVerified;
  final String verificationStatus; // 'Pending' | 'Verified' | 'Rejected'
  final DateTime? verifiedAt;
  final String verifiedBy;

  TeacherModel({
    required this.uid,
    required this.name,
    required this.phoneNumber,
    required this.qualification,
    required this.experience,
    required this.fees,
    required this.teachingMode,
    required this.subjects,
    required this.classes,
    required this.selectedAreas,
    required this.profileImageUrl,
    required this.about,
    this.isVerified = false,
    this.verificationStatus = 'Pending',
    this.verifiedAt,
    this.verifiedBy = '',
  });

  factory TeacherModel.fromJson(Map<String, dynamic> json) {
    final status = json['verificationStatus'] ?? (json['isVerified'] == true ? 'Verified' : 'Pending');
    return TeacherModel(
      uid: json['uid'] ?? '',
      name: json['name'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      qualification: json['qualification'] ?? '',
      experience: _parseInt(json['experience']),
      fees: _parseDouble(json['fees']),
      teachingMode: json['teachingMode'] ?? 'Both',
      subjects: List<String>.from(json['subjects'] ?? []),
      classes: List<String>.from(json['classes'] ?? []),
      selectedAreas: List<String>.from(json['selectedAreas'] ?? []),
      profileImageUrl: json['profileImageUrl'] ?? '',
      about: json['about'] ?? '',
      isVerified: json['isVerified'] ?? (status == 'Verified'),
      verificationStatus: status,
      verifiedAt: json['verifiedAt'] != null ? _parseDateTime(json['verifiedAt']) : null,
      verifiedBy: json['verifiedBy'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'phoneNumber': phoneNumber,
      'qualification': qualification,
      'experience': experience,
      'fees': fees,
      'teachingMode': teachingMode,
      'subjects': subjects,
      'classes': classes,
      'selectedAreas': selectedAreas,
      'profileImageUrl': profileImageUrl,
      'about': about,
      'isVerified': isVerified,
      'verificationStatus': verificationStatus,
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'verifiedBy': verifiedBy,
    };
  }

  static int _parseInt(dynamic val) {
    if (val is int) return val;
    if (val is double) return val.toInt();
    if (val is String) return int.tryParse(val) ?? 0;
    return 0;
  }

  static double _parseDouble(dynamic val) {
    if (val is double) return val;
    if (val is int) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
  }

  static DateTime? _parseDateTime(dynamic val) {
    if (val is Timestamp) {
      return val.toDate();
    } else if (val is String) {
      return DateTime.tryParse(val);
    }
    return null;
  }

  TeacherModel copyWith({
    String? uid,
    String? name,
    String? phoneNumber,
    String? qualification,
    int? experience,
    double? fees,
    String? teachingMode,
    List<String>? subjects,
    List<String>? classes,
    List<String>? selectedAreas,
    String? profileImageUrl,
    String? about,
    bool? isVerified,
    String? verificationStatus,
    DateTime? verifiedAt,
    String? verifiedBy,
  }) {
    return TeacherModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      qualification: qualification ?? this.qualification,
      experience: experience ?? this.experience,
      fees: fees ?? this.fees,
      teachingMode: teachingMode ?? this.teachingMode,
      subjects: subjects ?? this.subjects,
      classes: classes ?? this.classes,
      selectedAreas: selectedAreas ?? this.selectedAreas,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      about: about ?? this.about,
      isVerified: isVerified ?? this.isVerified,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
    );
  }
}
