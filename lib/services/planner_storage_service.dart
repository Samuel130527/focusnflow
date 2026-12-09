import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/study_task.dart';

class PlannerStorageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUserId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _tasks {
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('study_tasks');
  }

  String createTaskId() {
    return _tasks.doc().id;
  }

  Stream<List<StudyTask>> watchTasks() {
    return _tasks
        .orderBy('deadline')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => StudyTask.fromMap(document.data()))
              .toList(),
        );
  }

  Future<void> saveTask(StudyTask task) async {
    if (!task.isValid) {
      throw Exception('Invalid study task.');
    }

    await _tasks.doc(task.id).set({
      ...task.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTask(String taskId) async {
    await _tasks.doc(taskId).delete();
  }
}
