import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_notification.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUserId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in first.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _notifications {
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('notifications');
  }

  Stream<List<AppNotification>> watchNotifications({bool unreadOnly = false}) {
    Query<Map<String, dynamic>> query = _notifications;

    if (unreadOnly) {
      query = query.where('isRead', isEqualTo: false);
    }

    return query
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(AppNotification.fromFirestore).toList(),
        );
  }

  Stream<int> watchUnreadCount() {
    return _notifications
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markAsRead(String notificationId) async {
    await _notifications.doc(notificationId).update({'isRead': true});
  }

  Future<void> markAllAsRead() async {
    final collection = _notifications;

    final snapshot = await collection
        .where('isRead', isEqualTo: false)
        .get(const GetOptions(source: Source.server));

    const batchSize = 400;

    for (int offset = 0; offset < snapshot.docs.length; offset += batchSize) {
      final batch = _firestore.batch();

      final documents = snapshot.docs.skip(offset).take(batchSize);

      for (final document in documents) {
        batch.update(document.reference, {'isRead': true});
      }

      await batch.commit();
    }
  }
}
