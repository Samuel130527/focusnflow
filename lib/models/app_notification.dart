import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String message;
  final String groupId;
  final String groupName;
  final String sessionId;
  final String sessionTitle;
  final int revision;
  final bool isRead;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.groupId,
    required this.groupName,
    required this.sessionId,
    required this.sessionTitle,
    this.revision = 1,
    this.isRead = false,
    this.createdAt,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    final timestamp = data['createdAt'];

    return AppNotification(
      id: id,
      type: data['type'] as String? ?? 'unknown',
      title: data['title'] as String? ?? 'Notification',
      message: data['message'] as String? ?? '',
      groupId: data['groupId'] as String? ?? '',
      groupName: data['groupName'] as String? ?? '',
      sessionId: data['sessionId'] as String? ?? '',
      sessionTitle: data['sessionTitle'] as String? ?? '',
      revision: data['revision'] as int? ?? 1,
      isRead: data['isRead'] == true,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  factory AppNotification.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    return AppNotification.fromMap(document.id, document.data() ?? {});
  }

  bool get isUnread => !isRead;

  bool get isInvitation => type == 'session_invitation';

  bool get isConfirmed => type == 'session_confirmed';

  bool get isRevised => type == 'session_revised';

  bool get isCancelled => type == 'session_cancelled';

  bool get canOpenSession =>
      groupId.trim().isNotEmpty &&
      sessionId.trim().isNotEmpty &&
      !groupId.contains('/') &&
      !sessionId.contains('/') &&
      groupId != '.' &&
      groupId != '..' &&
      sessionId != '.' &&
      sessionId != '..';

  String get category {
    switch (type) {
      case 'session_invitation':
        return 'Invitation';
      case 'session_confirmed':
        return 'Confirmed';
      case 'session_revised':
        return 'Updated';
      case 'session_cancelled':
        return 'Cancelled';
      default:
        return 'General';
    }
  }
}
