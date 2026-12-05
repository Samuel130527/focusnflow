import 'package:cloud_firestore/cloud_firestore.dart';

class GroupMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime? createdAt;
  final bool isDeleted;
  final bool hasPendingWrites;

  const GroupMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.createdAt,
    this.isDeleted = false,
    this.hasPendingWrites = false,
  });

  factory GroupMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};
    final timestamp = data['createdAt'];

    return GroupMessage(
      id: document.id,
      senderId: data['senderId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? 'Student',
      text: data['text'] as String? ?? '',
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
      isDeleted: data['isDeleted'] as bool? ?? false,
      hasPendingWrites: document.metadata.hasPendingWrites,
    );
  }

  static const int maxMessageLength = 1000;

  static bool isValidText(String value) {
    final trimmed = value.trim();

    return trimmed.isNotEmpty && trimmed.length <= maxMessageLength;
  }

  bool isSentBy(String userId) {
    return userId.isNotEmpty && senderId == userId;
  }

  bool canDelete(String userId) {
    return !isDeleted && isSentBy(userId);
  }

  String get displayText {
    return isDeleted ? 'This message was deleted.' : text;
  }

  bool get isPending {
    return hasPendingWrites || createdAt == null;
  }
}
