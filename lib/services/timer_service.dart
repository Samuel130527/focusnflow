import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/study_timer.dart';

import 'dart:async';

import 'analytics_service.dart';

class TimerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  DateTime? _serverReference;
  final Stopwatch _clock = Stopwatch();

  DateTime get serverNow {
    final reference = _serverReference;

    if (reference == null) {
      return DateTime.now();
    }

    return reference.add(_clock.elapsed);
  }

  bool get isSynchronized => _serverReference != null;

  Stream<StudyTimer> watchTimer(String groupId) {
    return _firestore
        .collection('study_groups')
        .doc(groupId)
        .collection('timers')
        .doc('shared')
        .snapshots()
        .map(StudyTimer.fromFirestore);
  }

  Future<void> controlTimer({
    required String groupId,
    required String action,
    int? studyMinutes,
    int? breakMinutes,
  }) async {
    final requestClock = Stopwatch()..start();

    try {
      final result = await _functions.httpsCallable('controlStudyTimer').call({
        'groupId': groupId,
        'action': action,
        'studyMinutes': ?studyMinutes,
        'breakMinutes': ?breakMinutes,
      });

      requestClock.stop();

      final data = Map<String, dynamic>.from(result.data as Map);

      final serverTime = data['serverTime'] as num?;

      if (serverTime != null) {
        _serverReference = DateTime.fromMillisecondsSinceEpoch(
          serverTime.toInt(),
          isUtc: true,
        ).add(Duration(milliseconds: requestClock.elapsedMilliseconds ~/ 2));

        _clock
          ..reset()
          ..start();
      }
      if (action == 'start' && data['phase'] == 'study') {
        unawaited(AnalyticsService.instance.logTimerStarted());
      }
    } on FirebaseFunctionsException catch (error) {
      throw Exception(error.message ?? 'Timer operation failed.');
    }
  }

  Future<void> synchronizeClock(String groupId) {
    return controlTimer(groupId: groupId, action: 'sync');
  }
}
