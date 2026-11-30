import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/student_profile.dart';

class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> saveProfile(StudentProfile profile) async {
    final user = _auth.currentUser;

    if (user == null || user.uid != profile.uid) {
      throw StateError('Unauthorized profile access');
    }

    await _firestore.collection('users').doc(user.uid).set({
      ...profile.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<StudentProfile?> getProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not signed in');
    }

    final document = await _firestore.collection('users').doc(user.uid).get();

    final data = document.data();

    if (data == null) return null;

    return StudentProfile.fromMap(data);
  }
}
