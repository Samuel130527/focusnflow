import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/app_notification.dart';

void main() {
  AppNotification makeNotification({
    String type = 'session_invitation',
    bool isRead = false,
    String groupId = 'group1',
    String sessionId = 'session1',
  }) {
    return AppNotification(
      id: 'notification1',
      type: type,
      title: 'Study Session',
      message: 'Test notification',
      groupId: groupId,
      groupName: 'Cybersecurity',
      sessionId: sessionId,
      sessionTitle: 'Exam Review',
      isRead: isRead,
    );
  }

  group('AppNotification', () {
    test('identifies unread notification', () {
      expect(makeNotification().isUnread, isTrue);
    });

    test('identifies read notification', () {
      expect(makeNotification(isRead: true).isUnread, isFalse);
    });

    test('identifies invitation', () {
      final item = makeNotification();

      expect(item.isInvitation, isTrue);
      expect(item.category, 'Invitation');
    });

    test('identifies confirmation', () {
      final item = makeNotification(type: 'session_confirmed');

      expect(item.isConfirmed, isTrue);
      expect(item.category, 'Confirmed');
    });

    test('identifies revision', () {
      final item = makeNotification(type: 'session_revised');

      expect(item.isRevised, isTrue);
      expect(item.category, 'Updated');
    });

    test('identifies cancellation', () {
      final item = makeNotification(type: 'session_cancelled');

      expect(item.isCancelled, isTrue);
      expect(item.category, 'Cancelled');
    });

    test('handles unknown notification type', () {
      final item = makeNotification(type: 'unknown');

      expect(item.category, 'General');
      expect(item.isInvitation, isFalse);
    });

    test('valid session navigation', () {
      expect(makeNotification().canOpenSession, isTrue);
    });

    test('rejects empty group ID', () {
      expect(makeNotification(groupId: '').canOpenSession, isFalse);
    });

    test('rejects empty session ID', () {
      expect(makeNotification(sessionId: '').canOpenSession, isFalse);
    });

    test('rejects whitespace IDs', () {
      expect(makeNotification(groupId: '   ').canOpenSession, isFalse);
    });

    test('rejects nested document path', () {
      expect(makeNotification(sessionId: 'a/b').canOpenSession, isFalse);
    });

    test('rejects relative path IDs', () {
      expect(makeNotification(groupId: '..').canOpenSession, isFalse);
    });

    test('parses Firestore timestamp', () {
      final date = DateTime.utc(2026, 12, 12);

      final item = AppNotification.fromMap('notification1', {
        'createdAt': Timestamp.fromDate(date),
      });

      expect(
        item.createdAt?.millisecondsSinceEpoch,
        date.millisecondsSinceEpoch,
      );
    });

    test('handles missing timestamp', () {
      final item = AppNotification.fromMap('notification1', {});

      expect(item.createdAt, isNull);
    });

    test('handles missing optional data', () {
      final item = AppNotification.fromMap('notification1', {});

      expect(item.title, 'Notification');
      expect(item.revision, 1);
      expect(item.isRead, isFalse);
      expect(item.canOpenSession, isFalse);
    });

    test('parses notification data', () {
      final item = AppNotification.fromMap('notification1', {
        'type': 'session_revised',
        'title': 'Session Updated',
        'message': 'Review your invitation',
        'groupId': 'group1',
        'groupName': 'Cybersecurity',
        'sessionId': 'session1',
        'sessionTitle': 'Exam Review',
        'revision': 2,
        'isRead': true,
      });

      expect(item.id, 'notification1');
      expect(item.isRevised, isTrue);
      expect(item.revision, 2);
      expect(item.isRead, isTrue);
      expect(item.canOpenSession, isTrue);
      expect(item.sessionTitle, 'Exam Review');
    });
  });
}
