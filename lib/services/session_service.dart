import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/study_session.dart';

import 'dart:async';

import 'analytics_service.dart';

class SessionService {
  static const bool _useBackend = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  Future<Map<String, dynamic>> _callBackend(
    String name,
    Map<String, dynamic> data,
  ) async {
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable(name)
          .call(data);

      return Map<String, dynamic>.from(result.data as Map);
    } on FirebaseFunctionsException catch (error) {
      throw Exception(error.message ?? 'Backend request failed.');
    }
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUserId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _groupRef(String groupId) {
    return _firestore.collection('study_groups').doc(groupId);
  }

  CollectionReference<Map<String, dynamic>> _sessions(String groupId) {
    return _groupRef(groupId).collection('sessions');
  }

  // Check accepted study sessions across all active groups.
  Future<void> _checkScheduleConflict({
    required String userId,
    required DateTime startTime,
    required DateTime endTime,
    String? excludedGroupId,
    String? excludedSessionId,
  }) async {
    final groups = await _firestore
        .collection('study_groups')
        .where('memberIds', arrayContains: userId)
        .get(const GetOptions(source: Source.server));

    for (final group in groups.docs) {
      if (group.data()['isActive'] != true) {
        continue;
      }

      final sessions = await _sessions(group.id)
          .where('startTime', isLessThan: Timestamp.fromDate(endTime))
          .get(const GetOptions(source: Source.server));

      for (final document in sessions.docs) {
        // Exclude the session currently being revised
        // or accepted.
        if (group.id == excludedGroupId && document.id == excludedSessionId) {
          continue;
        }

        final session = StudySession.fromFirestore(document);

        // Ignore cancelled and completed sessions.
        if (!session.isActive) {
          continue;
        }

        // Pending and declined invitations do not
        // count as accepted commitments.
        if (!session.hasAccepted(userId)) {
          continue;
        }

        // Check whether the two time intervals overlap.
        if (session.overlapsWith(startTime, endTime)) {
          throw Exception(
            'Schedule conflict: You have already accepted '
            '"${session.title}" during this time. '
            'Please choose a different time.',
          );
        }
      }
    }
  }

  // Verify active group membership.
  List<String> _validateMembership(Map<String, dynamic>? data, String userId) {
    if (data == null || data['isActive'] != true) {
      throw Exception('This study group is unavailable.');
    }

    final members = List<String>.from(data['memberIds'] ?? []);

    if (!members.contains(userId)) {
      throw Exception('You are not a member of this group.');
    }

    return members;
  }

  // Validate session information and duration.
  void _validateSession({
    required String title,
    required String description,
    required String location,
    required DateTime startTime,
    required DateTime endTime,
  }) {
    if (title.trim().isEmpty || title.trim().length > 100) {
      throw Exception('Enter a valid session title.');
    }

    if (description.trim().length > 500) {
      throw Exception('Description is too long.');
    }

    if (location.trim().isEmpty || location.trim().length > 150) {
      throw Exception('Enter a valid session location.');
    }

    if (!startTime.isAfter(DateTime.now())) {
      throw Exception('Session must start in the future.');
    }

    if (!StudySession.isValidDuration(startTime, endTime)) {
      throw Exception(
        'Session duration must be between '
        '15 minutes and 4 hours.',
      );
    }
  }

  // Create a new study session.
  Future<String> createSession({
    required String groupId,
    required String title,
    required String description,
    required String location,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    if (_useBackend) {
      final result = await _callBackend('createStudySession', {
        'groupId': groupId,
        'title': title,
        'description': description,
        'location': location,
        'startTime': startTime.millisecondsSinceEpoch,
        'endTime': endTime.millisecondsSinceEpoch,
      });

      final sessionId = result['sessionId'] as String;

      unawaited(AnalyticsService.instance.logSessionCreated());

      return sessionId;
    }

    final userId = currentUserId;

    _validateSession(
      title: title,
      description: description,
      location: location,
      startTime: startTime,
      endTime: endTime,
    );

    // Prevent overlapping organizer commitments.
    await _checkScheduleConflict(
      userId: userId,
      startTime: startTime,
      endTime: endTime,
    );

    final sessionRef = _sessions(groupId).doc();

    await _firestore.runTransaction((transaction) async {
      final group = await transaction.get(_groupRef(groupId));

      final members = _validateMembership(group.data(), userId);

      transaction.set(sessionRef, {
        'groupId': groupId,
        'title': title.trim(),
        'description': description.trim(),
        'location': location.trim(),
        'organizerId': userId,
        'startTime': Timestamp.fromDate(startTime),
        'endTime': Timestamp.fromDate(endTime),
        'participantIds': members,
        'acceptedIds': [userId],
        'declinedIds': <String>[],
        'status': members.length == 1 ? 'confirmed' : 'proposed',
        'revision': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    unawaited(AnalyticsService.instance.logSessionCreated());

    return sessionRef.id;
  }

  // Listen to group sessions in real time.
  Stream<List<StudySession>> watchSessions(String groupId) {
    return _sessions(groupId)
        .orderBy('startTime')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(StudySession.fromFirestore).toList(),
        );
  }

  // Listen to an individual session.
  Stream<StudySession?> watchSession(String groupId, String sessionId) {
    return _sessions(groupId)
        .doc(sessionId)
        .snapshots()
        .map(
          (document) =>
              document.exists ? StudySession.fromFirestore(document) : null,
        );
  }

  // Accept or decline a session invitation.
  Future<void> respondToSession({
    required String groupId,
    required String sessionId,
    required bool accept,
    required int expectedRevision,
  }) async {
    if (_useBackend) {
      await _callBackend('respondToStudySession', {
        'groupId': groupId,
        'sessionId': sessionId,
        'accept': accept,
        'expectedRevision': expectedRevision,
      });

      return;
    }

    final userId = currentUserId;

    final sessionRef = _sessions(groupId).doc(sessionId);

    // Conflict checking is required only when accepting.
    if (accept) {
      final document = await sessionRef.get(
        const GetOptions(source: Source.server),
      );

      if (!document.exists) {
        throw Exception('Session not found.');
      }

      final session = StudySession.fromFirestore(document);

      if (!session.isActive || !session.startTime.isAfter(DateTime.now())) {
        throw Exception('This session is no longer available.');
      }

      if (session.revision != expectedRevision) {
        throw Exception(
          'The session was revised. '
          'Review the updated schedule.',
        );
      }

      if (!session.isParticipant(userId)) {
        throw Exception('You were not invited to this session.');
      }

      if (session.isOrganizer(userId)) {
        throw Exception(
          'Organizers must revise or cancel '
          'their session.',
        );
      }

      await _checkScheduleConflict(
        userId: userId,
        startTime: session.startTime,
        endTime: session.endTime,
        excludedGroupId: groupId,
        excludedSessionId: sessionId,
      );
    }

    await _firestore.runTransaction((transaction) async {
      final group = await transaction.get(_groupRef(groupId));

      final document = await transaction.get(sessionRef);

      _validateMembership(group.data(), userId);

      if (!document.exists) {
        throw Exception('Session not found.');
      }

      final session = StudySession.fromFirestore(document);

      if (!session.isActive || !session.startTime.isAfter(DateTime.now())) {
        throw Exception('This session is no longer available.');
      }

      if (session.revision != expectedRevision) {
        throw Exception(
          'The session was revised. '
          'Review the updated schedule.',
        );
      }

      if (!session.isParticipant(userId)) {
        throw Exception('You were not invited to this session.');
      }

      if (session.isOrganizer(userId)) {
        throw Exception(
          'Organizers must revise or cancel '
          'their session.',
        );
      }

      final accepted = session.acceptedIds.toSet();

      final declined = session.declinedIds.toSet();

      if (accept) {
        accepted.add(userId);
        declined.remove(userId);
      } else {
        declined.add(userId);
        accepted.remove(userId);
      }

      final allAccepted = session.participantIds.every(accepted.contains);

      transaction.update(sessionRef, {
        'acceptedIds': accepted.toList(),
        'declinedIds': declined.toList(),
        'status': allAccepted ? 'confirmed' : 'proposed',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Revise an existing study session.
  Future<void> reviseSession({
    required String groupId,
    required String sessionId,
    required String title,
    required String description,
    required String location,
    required DateTime startTime,
    required DateTime endTime,
    required int expectedRevision,
  }) async {
    if (_useBackend) {
      await _callBackend('reviseStudySession', {
        'groupId': groupId,
        'sessionId': sessionId,
        'title': title,
        'description': description,
        'location': location,
        'startTime': startTime.millisecondsSinceEpoch,
        'endTime': endTime.millisecondsSinceEpoch,
        'expectedRevision': expectedRevision,
      });

      return;
    }

    final userId = currentUserId;

    final sessionRef = _sessions(groupId).doc(sessionId);

    _validateSession(
      title: title,
      description: description,
      location: location,
      startTime: startTime,
      endTime: endTime,
    );

    // Check the organizer's revised schedule.
    // Exclude the session being revised.
    await _checkScheduleConflict(
      userId: userId,
      startTime: startTime,
      endTime: endTime,
      excludedGroupId: groupId,
      excludedSessionId: sessionId,
    );

    await _firestore.runTransaction((transaction) async {
      final group = await transaction.get(_groupRef(groupId));

      final document = await transaction.get(sessionRef);

      final members = _validateMembership(group.data(), userId);

      if (!document.exists) {
        throw Exception('Session not found.');
      }

      final session = StudySession.fromFirestore(document);

      if (!session.isOrganizer(userId)) {
        throw Exception('Only the organizer can revise a session.');
      }

      if (!session.isActive || !session.startTime.isAfter(DateTime.now())) {
        throw Exception('This session cannot be revised.');
      }

      if (session.revision != expectedRevision) {
        throw Exception('Session has already been updated.');
      }

      // Reset participant responses after revision.
      transaction.update(sessionRef, {
        'title': title.trim(),
        'description': description.trim(),
        'location': location.trim(),
        'startTime': Timestamp.fromDate(startTime),
        'endTime': Timestamp.fromDate(endTime),
        'participantIds': members,
        'acceptedIds': [userId],
        'declinedIds': <String>[],
        'status': members.length == 1 ? 'confirmed' : 'proposed',
        'revision': session.revision + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Cancel a study session.
  Future<void> cancelSession({
    required String groupId,
    required String sessionId,
  }) async {
    if (_useBackend) {
      await _callBackend('cancelStudySession', {
        'groupId': groupId,
        'sessionId': sessionId,
      });

      return;
    }

    final userId = currentUserId;

    final sessionRef = _sessions(groupId).doc(sessionId);

    await _firestore.runTransaction((transaction) async {
      final group = await transaction.get(_groupRef(groupId));

      final document = await transaction.get(sessionRef);

      _validateMembership(group.data(), userId);

      if (!document.exists) {
        throw Exception('Session not found.');
      }

      final session = StudySession.fromFirestore(document);

      if (!session.isOrganizer(userId)) {
        throw Exception('Only the organizer can cancel a session.');
      }

      if (!session.isActive || !session.startTime.isAfter(DateTime.now())) {
        throw Exception('This session cannot be cancelled.');
      }

      transaction.update(sessionRef, {
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
