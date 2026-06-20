import 'package:flutter_test/flutter_test.dart';
import 'package:eklavya_home_tuition/models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() {
  group('UserModel Tests', () {
    test('Should parse json correctly', () {
      final now = DateTime.now();
      final json = {
        'uid': '12345',
        'role': 'parent',
        'createdAt': Timestamp.fromDate(now),
        'displayName': 'John Doe',
        'photoUrl': 'https://example.com/photo.jpg',
      };

      final user = UserModel.fromJson(json);

      expect(user.uid, '12345');
      expect(user.role, 'parent');
      expect(user.displayName, 'John Doe');
      expect(user.photoUrl, 'https://example.com/photo.jpg');
    });

    test('Should serialize to json correctly', () {
      final now = DateTime.now();
      final user = UserModel(
        uid: '12345',
        role: 'parent',
        createdAt: now,
        displayName: 'John Doe',
        photoUrl: 'https://example.com/photo.jpg',
      );

      final json = user.toJson();

      expect(json['uid'], '12345');
      expect(json['role'], 'parent');
      expect(json['displayName'], 'John Doe');
      expect(json['photoUrl'], 'https://example.com/photo.jpg');
      expect(json['createdAt'], isA<Timestamp>());
    });
  });
}
