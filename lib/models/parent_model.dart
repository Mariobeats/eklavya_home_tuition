class ParentModel {
  final String uid;
  final String name;
  final String phoneNumber;
  final String address;
  final String profileImageUrl;

  ParentModel({
    required this.uid,
    required this.name,
    required this.phoneNumber,
    required this.address,
    required this.profileImageUrl,
  });

  factory ParentModel.fromJson(Map<String, dynamic> json) {
    return ParentModel(
      uid: json['uid'] ?? '',
      name: json['name'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      address: json['address'] ?? '',
      profileImageUrl: json['profileImageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'phoneNumber': phoneNumber,
      'address': address,
      'profileImageUrl': profileImageUrl,
    };
  }

  ParentModel copyWith({
    String? uid,
    String? name,
    String? phoneNumber,
    String? address,
    String? profileImageUrl,
  }) {
    return ParentModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
    );
  }
}
