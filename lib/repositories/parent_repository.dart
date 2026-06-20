import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/parent_model.dart';

abstract class ParentRepository {
  Future<ParentModel?> getParentProfile(String uid);
  Future<void> saveParentProfile(ParentModel parent);
  Stream<List<ParentModel>> getAllParents();
}

class ParentRepositoryImpl implements ParentRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Future<ParentModel?> getParentProfile(String uid) async {
    try {
      final doc = await _firestore.collection('parent_profiles').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return ParentModel.fromJson(doc.data()!);
      }
    } catch (e) {
      // Handle error
    }
    return null;
  }

  @override
  Future<void> saveParentProfile(ParentModel parent) async {
    await _firestore
        .collection('parent_profiles')
        .doc(parent.uid)
        .set(parent.toJson(), SetOptions(merge: true));
  }

  @override
  Stream<List<ParentModel>> getAllParents() {
    return _firestore.collection('parent_profiles').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ParentModel.fromJson(doc.data())).toList();
    });
  }
}
