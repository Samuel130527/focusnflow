import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/study_session.dart';

void main() {
  final start = DateTime(2026, 12, 8, 14);
  final end = DateTime(2026, 12, 8, 15);

  StudySession createSession({
    String status = 'proposed',
    List<String> acceptedIds = const ['owner'],
    List<String> declinedIds = const [],
    DateTime? startTime,
    DateTime? endTime,
    int revision = 1,
  }) {
    return StudySession(
      id: 'session_001',
      groupId: 'group_001',
      title: 'Cybersecurity Study Session',
      description: 'Study session testing',
      location: 'Library A101',
      organizerId: 'owner',
      startTime: startTime ?? start,
      endTime: endTime ?? end,
      participantIds: const ['owner', 'student'],
      acceptedIds: acceptedIds,
      declinedIds: declinedIds,
      status: status,
      revision: revision,
    );
  }

  group('Session duration validation', () {
    test('One-hour session is valid', () {
      expect(StudySession.isValidDuration(start, end), isTrue);
    });

    test('Minimum 15-minute duration is valid', () {
      expect(
        StudySession.isValidDuration(
          start,
          start.add(const Duration(minutes: 15)),
        ),
        isTrue,
      );
    });

    test('Maximum four-hour duration is valid', () {
      expect(
        StudySession.isValidDuration(
          start,
          start.add(const Duration(hours: 4)),
        ),
        isTrue,
      );
    });

    test('Duration below 15 minutes is invalid', () {
      expect(
        StudySession.isValidDuration(
          start,
          start.add(const Duration(minutes: 14)),
        ),
        isFalse,
      );
    });

    test('Duration above four hours is invalid', () {
      expect(
        StudySession.isValidDuration(
          start,
          start.add(const Duration(hours: 4, minutes: 1)),
        ),
        isFalse,
      );
    });

    test('Zero duration is invalid', () {
      expect(StudySession.isValidDuration(start, start), isFalse);
    });

    test('Negative duration is invalid', () {
      expect(StudySession.isValidDuration(end, start), isFalse);
    });

    test('Duration calculation returns 60 minutes', () {
      expect(createSession().durationMinutes, 60);
    });
  });

  group('Schedule conflict detection', () {
    test('Identical session times overlap', () {
      expect(createSession().overlapsWith(start, end), isTrue);
    });

    test('Partial overlap at the end is detected', () {
      expect(
        createSession().overlapsWith(
          DateTime(2026, 12, 8, 14, 30),
          DateTime(2026, 12, 8, 15, 30),
        ),
        isTrue,
      );
    });

    test('Partial overlap at the beginning is detected', () {
      expect(
        createSession().overlapsWith(
          DateTime(2026, 12, 8, 13, 30),
          DateTime(2026, 12, 8, 14, 30),
        ),
        isTrue,
      );
    });

    test('Fully contained session overlaps', () {
      expect(
        createSession().overlapsWith(
          DateTime(2026, 12, 8, 14, 15),
          DateTime(2026, 12, 8, 14, 45),
        ),
        isTrue,
      );
    });

    test('Session containing existing session overlaps', () {
      expect(
        createSession().overlapsWith(
          DateTime(2026, 12, 8, 13),
          DateTime(2026, 12, 8, 16),
        ),
        isTrue,
      );
    });

    test('Back-to-back session after existing is allowed', () {
      expect(
        createSession().overlapsWith(end, end.add(const Duration(hours: 1))),
        isFalse,
      );
    });

    test('Back-to-back session before existing is allowed', () {
      expect(
        createSession().overlapsWith(
          start.subtract(const Duration(hours: 1)),
          start,
        ),
        isFalse,
      );
    });

    test('Non-overlapping session is allowed', () {
      expect(
        createSession().overlapsWith(
          DateTime(2026, 12, 8, 17),
          DateTime(2026, 12, 8, 18),
        ),
        isFalse,
      );
    });

    test('Invalid comparison time range does not overlap', () {
      expect(createSession().overlapsWith(end, start), isFalse);
    });

    test('Invalid existing time range does not overlap', () {
      final session = createSession(startTime: end, endTime: start);

      expect(session.overlapsWith(start, end), isFalse);
    });

    test('Sessions on different days do not overlap', () {
      expect(
        createSession().overlapsWith(
          DateTime(2026, 12, 9, 14),
          DateTime(2026, 12, 9, 15),
        ),
        isFalse,
      );
    });
  });

  group('Participant responses', () {
    test('Organizer is correctly identified', () {
      expect(createSession().isOrganizer('owner'), isTrue);
      expect(createSession().isOrganizer('student'), isFalse);
    });

    test('Invited participant is identified', () {
      expect(createSession().isParticipant('student'), isTrue);
    });

    test('Uninvited user is not a participant', () {
      expect(createSession().isParticipant('outsider'), isFalse);
    });

    test('Organizer has already accepted', () {
      expect(createSession().hasAccepted('owner'), isTrue);
    });

    test('Student has pending response', () {
      expect(createSession().hasPendingResponse('student'), isTrue);
    });

    test('Pending response count is correct', () {
      expect(createSession().pendingCount, 1);
    });

    test('All participants have accepted', () {
      final session = createSession(
        acceptedIds: ['owner', 'student'],
        status: 'confirmed',
      );

      expect(session.allParticipantsAccepted, isTrue);
      expect(session.pendingCount, 0);
    });

    test('Declined participant is correctly identified', () {
      final session = createSession(declinedIds: ['student']);

      expect(session.hasDeclined('student'), isTrue);
      expect(session.hasPendingResponse('student'), isFalse);
      expect(session.allParticipantsAccepted, isFalse);
    });

    test('Revision can represent reset participant responses', () {
      final session = createSession(
        revision: 2,
        acceptedIds: ['owner'],
        declinedIds: [],
      );

      expect(session.revision, 2);
      expect(session.pendingCount, 1);
      expect(session.hasAccepted('student'), isFalse);
    });
  });

  group('Session status validation', () {
    test('Proposed session is active', () {
      final session = createSession(status: 'proposed');

      expect(session.isProposed, isTrue);
      expect(session.isActive, isTrue);
    });

    test('Confirmed session is active', () {
      final session = createSession(
        status: 'confirmed',
        acceptedIds: ['owner', 'student'],
      );

      expect(session.isConfirmed, isTrue);
      expect(session.isActive, isTrue);
    });

    test('Cancelled session is inactive', () {
      final session = createSession(status: 'cancelled');

      expect(session.isCancelled, isTrue);
      expect(session.isActive, isFalse);
    });

    test('Completed session is inactive', () {
      final session = createSession(status: 'completed');

      expect(session.isCompleted, isTrue);
      expect(session.isActive, isFalse);
    });
  });
}
