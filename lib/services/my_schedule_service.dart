import 'dart:async';

import '../models/study_group.dart';
import '../models/study_session.dart';
import 'group_service.dart';
import 'session_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_plan.dart';

class ScheduledSession {
  final StudyGroup group;
  final StudySession session;

  const ScheduledSession({required this.group, required this.session});
}

class MyScheduleService {
  final _groupService = GroupService();
  final _sessionService = SessionService();

  String get currentUserId => _groupService.currentUserId;

  Future<List<AvailabilityWindow>> fetchBusyPeriods({
    required DateTime from,
    required DateTime until,
  }) async {
    final userId = currentUserId;
    final firestore = FirebaseFirestore.instance;

    final groups = await firestore
        .collection('study_groups')
        .where('memberIds', arrayContains: userId)
        .where('isActive', isEqualTo: true)
        .get(const GetOptions(source: Source.server));

    final busyPeriods = <AvailabilityWindow>[];

    for (final document in groups.docs) {
      final group = StudyGroup.fromFirestore(document);

      if (!group.isActive ||
          !group.hasValidMembership ||
          !group.isMember(userId)) {
        continue;
      }

      final snapshot = await document.reference
          .collection('sessions')
          .where('acceptedIds', arrayContains: userId)
          .where('startTime', isLessThan: Timestamp.fromDate(until))
          .get(const GetOptions(source: Source.server));

      for (final document in snapshot.docs) {
        final session = StudySession.fromFirestore(document);

        if (!session.hasValidTimeRange ||
            session.isCancelled ||
            session.isCompleted ||
            !session.hasAccepted(userId)) {
          continue;
        }

        if (!session.endTime.isAfter(from)) {
          continue;
        }

        busyPeriods.add(
          AvailabilityWindow(start: session.startTime, end: session.endTime),
        );
      }
    }

    return busyPeriods;
  }

  Stream<List<ScheduledSession>> watchMySchedule() {
    final userId = currentUserId;

    final groups = <String, StudyGroup>{};

    final sessions = <String, List<StudySession>>{};

    final subscriptions = <String, StreamSubscription<List<StudySession>>>{};

    final generations = <String, int>{};

    int generation = 0;
    bool disposed = false;

    StreamSubscription<List<StudyGroup>>? groupSubscription;

    late final StreamController<List<ScheduledSession>> controller;

    void publish() {
      if (disposed || controller.isClosed) return;

      if (groups.keys.any((id) => !sessions.containsKey(id))) {
        return;
      }

      final result = <ScheduledSession>[];

      for (final entry in sessions.entries) {
        final group = groups[entry.key];

        if (group == null) continue;

        for (final session in entry.value) {
          if (!session.isParticipant(userId)) {
            continue;
          }

          result.add(ScheduledSession(group: group, session: session));
        }
      }

      result.sort((a, b) => a.session.startTime.compareTo(b.session.startTime));

      controller.add(result);
    }

    void reportError(Object error, StackTrace stack) {
      if (!disposed && !controller.isClosed) {
        controller.addError(error, stack);
      }
    }

    controller = StreamController<List<ScheduledSession>>(
      onListen: () {
        groupSubscription = _groupService.watchMyGroups().listen((
          updatedGroups,
        ) {
          if (disposed) return;

          final activeGroups = updatedGroups
              .where(
                (group) =>
                    group.isActive &&
                    group.hasValidMembership &&
                    group.isMember(userId),
              )
              .toList();

          final activeIds = activeGroups.map((group) => group.id).toSet();

          final removedIds = groups.keys
              .where((id) => !activeIds.contains(id))
              .toList();

          for (final id in removedIds) {
            groups.remove(id);
            sessions.remove(id);
            generations.remove(id);

            final subscription = subscriptions.remove(id);

            if (subscription != null) {
              unawaited(subscription.cancel());
            }
          }

          for (final group in activeGroups) {
            groups[group.id] = group;

            if (subscriptions.containsKey(group.id)) {
              continue;
            }

            final token = ++generation;
            generations[group.id] = token;

            subscriptions[group.id] = _sessionService
                .watchSessions(group.id)
                .listen(
                  (updatedSessions) {
                    if (disposed || generations[group.id] != token) {
                      return;
                    }

                    sessions[group.id] = updatedSessions;

                    publish();
                  },
                  onError: (Object error, StackTrace stack) {
                    if (generations[group.id] == token) {
                      reportError(error, stack);
                    }
                  },
                );
          }

          publish();
        }, onError: reportError);
      },
      onCancel: () async {
        disposed = true;

        await groupSubscription?.cancel();

        await Future.wait(
          subscriptions.values.map((subscription) => subscription.cancel()),
        );

        subscriptions.clear();
        groups.clear();
        sessions.clear();
        generations.clear();
      },
    );

    return controller.stream;
  }
}
