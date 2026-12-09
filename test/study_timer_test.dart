import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/study_timer.dart';

void main() {
  final now = DateTime.utc(2026, 12, 8, 15);

  group('StudyTimer default state', () {
    test('default timer is idle', () {
      const timer = StudyTimer();
      expect(timer.status, 'idle');
    });

    test('default study duration is 25 minutes', () {
      const timer = StudyTimer();
      expect(timer.studyMinutes, 25);
    });

    test('default break duration is 5 minutes', () {
      const timer = StudyTimer();
      expect(timer.breakMinutes, 5);
    });

    test('default remaining time is 1500 seconds', () {
      const timer = StudyTimer();
      expect(timer.remainingAt(now), 1500);
    });

    test('default display is 25:00', () {
      const timer = StudyTimer();
      expect(timer.formattedTime(now), '25:00');
    });
  });

  group('Running timer', () {
    test('calculates remaining time from end timestamp', () {
      final timer = StudyTimer(
        status: 'running',
        endsAt: now.add(const Duration(minutes: 10)),
      );

      expect(timer.remainingAt(now), 600);
    });

    test('countdown decreases with elapsed time', () {
      final timer = StudyTimer(
        status: 'running',
        endsAt: now.add(const Duration(minutes: 10)),
      );

      expect(timer.remainingAt(now.add(const Duration(minutes: 2))), 480);
    });

    test('expired timer returns zero', () {
      final timer = StudyTimer(
        status: 'running',
        endsAt: now.subtract(const Duration(seconds: 5)),
      );

      expect(timer.remainingAt(now), 0);
    });

    test('expired timer is completed', () {
      final timer = StudyTimer(status: 'running', endsAt: now);

      expect(timer.isCompletedAt(now), isTrue);
    });

    test('active timer is not completed', () {
      final timer = StudyTimer(
        status: 'running',
        endsAt: now.add(const Duration(seconds: 30)),
      );

      expect(timer.isCompletedAt(now), isFalse);
    });

    test('remaining time rounds up fractional seconds', () {
      final timer = StudyTimer(
        status: 'running',
        endsAt: now.add(const Duration(milliseconds: 1500)),
      );

      expect(timer.remainingAt(now), 2);
    });

    test('remaining time cannot exceed total duration', () {
      final timer = StudyTimer(
        status: 'running',
        endsAt: now.add(const Duration(hours: 2)),
      );

      expect(timer.remainingAt(now), 1500);
    });
  });

  group('Paused timer', () {
    test('paused timer retains remaining seconds', () {
      const timer = StudyTimer(status: 'paused', remainingSeconds: 300);

      expect(timer.remainingAt(now), 300);
    });

    test('paused timer does not decrease over time', () {
      const timer = StudyTimer(status: 'paused', remainingSeconds: 300);

      expect(timer.remainingAt(now.add(const Duration(hours: 1))), 300);
    });

    test('paused state is correctly identified', () {
      const timer = StudyTimer(status: 'paused');
      expect(timer.isPaused, isTrue);
      expect(timer.isRunning, isFalse);
    });
  });

  group('Break phase and progress', () {
    test('break phase uses break duration', () {
      const timer = StudyTimer(
        phase: 'break',
        breakMinutes: 5,
        remainingSeconds: 300,
      );

      expect(timer.totalSeconds, 300);
      expect(timer.isStudyPhase, isFalse);
    });

    test('custom study duration is supported', () {
      const timer = StudyTimer(studyMinutes: 45, remainingSeconds: 2700);

      expect(timer.totalSeconds, 2700);
      expect(timer.formattedTime(now), '45:00');
    });

    test('initial progress is zero', () {
      const timer = StudyTimer();
      expect(timer.progressAt(now), 0);
    });

    test('halfway progress is 0.5', () {
      const timer = StudyTimer(remainingSeconds: 750);

      expect(timer.progressAt(now), 0.5);
    });

    test('completed progress is one', () {
      const timer = StudyTimer(status: 'completed', remainingSeconds: 0);

      expect(timer.progressAt(now), 1);
    });

    test('negative remaining time is clamped', () {
      const timer = StudyTimer(remainingSeconds: -10);

      expect(timer.remainingAt(now), 0);
    });

    test('display includes leading zeros', () {
      const timer = StudyTimer(remainingSeconds: 65);

      expect(timer.formattedTime(now), '01:05');
    });
  });
}
