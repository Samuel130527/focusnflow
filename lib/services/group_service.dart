import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/study_group.dart';

import 'dart:async';

import 'analytics_service.dart';

class GroupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _firestore.collection('study_groups');

  String get currentUserId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    return user.uid;
  }

  // Create a new study group.
  Future<String> createGroup({
    required String name,
    required String courseCode,
    required String description,
    required int maxMembers,
  }) async {
    final userId = currentUserId;

    final cleanName = name.trim();
    final cleanCourse = courseCode.trim().toUpperCase();
    final cleanDescription = description.trim();

    if (cleanName.isEmpty || cleanName.length > 80) {
      throw Exception('Group name must contain 1 to 80 characters.');
    }

    if (cleanCourse.isEmpty || cleanCourse.length > 20) {
      throw Exception('Enter a valid course code.');
    }

    if (cleanDescription.length > 500) {
      throw Exception('Description is too long.');
    }

    if (maxMembers < 2 || maxMembers > 20) {
      throw Exception('Group capacity must be between 2 and 20.');
    }

    final document = await _groups.add({
      'name': cleanName,
      'courseCode': cleanCourse,
      'description': cleanDescription,
      'ownerId': userId,
      'memberIds': [userId],
      'maxMembers': maxMembers,
      'memberCount': 1,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }

  // Watch all active study groups in real time.
  Stream<List<StudyGroup>> watchGroups() {
    return _groups
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(StudyGroup.fromFirestore).toList(),
        );
  }

  // Watch groups belonging to the current student.
  Stream<List<StudyGroup>> watchMyGroups() {
    final userId = currentUserId;

    return _groups
        .where('memberIds', arrayContains: userId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(StudyGroup.fromFirestore)
              .where((group) => group.isActive)
              .toList(),
        );
  }

  // Watch an individual group.
  Stream<StudyGroup?> watchGroup(String groupId) {
    return _groups.doc(groupId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;

      return StudyGroup.fromFirestore(snapshot);
    });
  }

  // Join a group using a Firestore transaction.
  Future<void> joinGroup(String groupId) async {
    final userId = currentUserId;
    final groupRef = _groups.doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(groupRef);

      if (!snapshot.exists) {
        throw Exception('Study group not found.');
      }

      final group = StudyGroup.fromFirestore(snapshot);

      if (!group.isActive) {
        throw Exception('This group is inactive.');
      }

      if (!group.hasValidMembership) {
        throw Exception('Invalid membership data.');
      }

      if (group.isMember(userId)) {
        throw Exception('You are already a member.');
      }

      if (group.isFull) {
        throw Exception('This group is full.');
      }

      final members = [...group.memberIds, userId];

      transaction.update(groupRef, {
        'memberIds': members,
        'memberCount': members.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    unawaited(AnalyticsService.instance.logGroupJoin());
  }

  // Leave a study group.
  Future<void> leaveGroup(String groupId) async {
    final userId = currentUserId;
    final groupRef = _groups.doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(groupRef);

      if (!snapshot.exists) {
        throw Exception('Study group not found.');
      }

      final group = StudyGroup.fromFirestore(snapshot);

      if (!group.hasValidMembership) {
        throw Exception('Invalid membership data.');
      }

      if (!group.isMember(userId)) {
        throw Exception('You are not a member of this group.');
      }

      if (group.isOwner(userId)) {
        throw Exception('The owner must close the group instead.');
      }

      final members = group.memberIds.where((id) => id != userId).toList();

      transaction.update(groupRef, {
        'memberIds': members,
        'memberCount': members.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Allow the group owner to remove a member.
  Future<void> removeMember(String groupId, String memberId) async {
    final userId = currentUserId;
    final groupRef = _groups.doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(groupRef);

      if (!snapshot.exists) {
        throw Exception('Study group not found.');
      }

      final group = StudyGroup.fromFirestore(snapshot);

      if (!group.isOwner(userId)) {
        throw Exception('Only the group owner can remove members.');
      }

      if (!group.hasValidMembership) {
        throw Exception('Invalid membership data.');
      }

      if (memberId == group.ownerId) {
        throw Exception('The group owner cannot be removed.');
      }

      if (!group.isMember(memberId)) {
        throw Exception('Member not found.');
      }

      final members = group.memberIds.where((id) => id != memberId).toList();

      transaction.update(groupRef, {
        'memberIds': members,
        'memberCount': members.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Allow the owner to close a study group.
  Future<void> closeGroup(String groupId) async {
    final userId = currentUserId;
    final groupRef = _groups.doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(groupRef);

      if (!snapshot.exists) {
        throw Exception('Study group not found.');
      }

      final group = StudyGroup.fromFirestore(snapshot);

      if (!group.isOwner(userId)) {
        throw Exception('Only the group owner can close the group.');
      }

      transaction.update(groupRef, {
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
