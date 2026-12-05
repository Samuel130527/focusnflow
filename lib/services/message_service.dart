import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/group_message.dart';

class MessageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUserId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('You must sign in first.');
    }

    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _groupRef(String groupId) {
    return _firestore.collection('study_groups').doc(groupId);
  }

  CollectionReference<Map<String, dynamic>> _messages(String groupId) {
    return _groupRef(groupId).collection('messages');
  }

  Future<void> _verifyMembership(String groupId) async {
    final userId = currentUserId;
    final snapshot = await _groupRef(groupId)
        .get(const GetOptions(source: Source.server));

    if (!snapshot.exists) {
      throw StateError('Study group does not exist.');
    }

    final data = snapshot.data()!;

    if (data['isActive'] != true) {
      throw StateError('This study group is closed.');
    }

    final members = List<String>.from(data['memberIds'] ?? []);

    if (!members.contains(userId)) {
      throw StateError('Only group members can access messages.');
    }
  }

  Future<String> _getSenderName() async {
    final userId = currentUserId;

    final profile = await _firestore
        .collection('users')
        .doc(userId)
        .get(const GetOptions(source: Source.server));

    final name = profile.data()?['fullName'];

    if (name is String && name.trim().isNotEmpty) {
      return name;
    }

    return 'Student';
  }

  Stream<List<GroupMessage>> watchMessages(String groupId) {
    return _messages(groupId)
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .limit(100)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => snapshot.docs
              .map(GroupMessage.fromFirestore)
              .toList()
              .reversed
              .toList(),
        );
  }

  Future<void> sendMessage({
    required String groupId,
    required String text,
  }) async {
    final messageText = text.trim();

    if (!GroupMessage.isValidText(messageText)) {
      throw ArgumentError('Message must contain 1 to 1000 characters.');
    }

    final userId = currentUserId;

    await _verifyMembership(groupId);

    final senderName = await _getSenderName();

    if (currentUserId != userId) {
      throw StateError('The signed-in account changed.');
    }

    await _messages(groupId).add({
      'senderId': userId,
      'senderName': senderName,
      'text': messageText,
      'createdAt': FieldValue.serverTimestamp(),
      'isDeleted': false,
    });
  }

  Future<void> deleteMessage({
    required String groupId,
    required String messageId,
  }) async {
    final userId = currentUserId;

    await _verifyMembership(groupId);

    final messageRef = _messages(groupId).doc(messageId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(messageRef);

      if (!snapshot.exists) {
        throw StateError('Message does not exist.');
      }

      final message = GroupMessage.fromFirestore(snapshot);

      if (!message.canDelete(userId)) {
        throw StateError('You cannot delete this message.');
      }

      transaction.update(messageRef, {'text': '', 'isDeleted': true});
    });
  }
}
