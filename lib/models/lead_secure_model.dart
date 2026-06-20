class LeadSecureModel {
  final String leadId;
  final String parentId;
  final String studentName;
  final String address;
  final String additionalNotes;

  LeadSecureModel({
    required this.leadId,
    required this.parentId,
    required this.studentName,
    required this.address,
    required this.additionalNotes,
  });

  factory LeadSecureModel.fromJson(Map<String, dynamic> json) {
    return LeadSecureModel(
      leadId: json['leadId'] ?? '',
      parentId: json['parentId'] ?? '',
      studentName: json['studentName'] ?? '',
      address: json['address'] ?? '',
      additionalNotes: json['additionalNotes'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'leadId': leadId,
      'parentId': parentId,
      'studentName': studentName,
      'address': address,
      'additionalNotes': additionalNotes,
    };
  }

  LeadSecureModel copyWith({
    String? leadId,
    String? parentId,
    String? studentName,
    String? address,
    String? additionalNotes,
  }) {
    return LeadSecureModel(
      leadId: leadId ?? this.leadId,
      parentId: parentId ?? this.parentId,
      studentName: studentName ?? this.studentName,
      address: address ?? this.address,
      additionalNotes: additionalNotes ?? this.additionalNotes,
    );
  }
}
