import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/study_task.dart';
import 'package:focusnflow/models/study_plan.dart';
import 'package:focusnflow/services/study_planner_service.dart';

void main() {
  final planner = StudyPlannerService();

  final now = DateTime(2026, 12, 9, 8);

  DateTime at(int hour, [int minute = 0]) {
    return DateTime(2026, 12, 9, hour, minute);
  }

  StudyTask task({
    String id = 'task1',
    int minutes = 60,
    int difficulty = 2,
    DateTime? deadline,
    List<String> prerequisites = const [],
  }) {
    return StudyTask(
      id: id,
      title: 'Study $id',
      courseCode: 'CSC6222',
      deadline: deadline ?? at(18),
      estimatedMinutes: minutes,
      difficulty: difficulty,
      prerequisiteIds: prerequisites,
    );
  }

  final availability = [AvailabilityWindow(start: at(9), end: at(18))];

  StudyPlan generate(
    List<StudyTask> tasks, {
    List<AvailabilityWindow>? windows,
  }) {
    return planner.generate(
      tasks: tasks,
      availability: windows ?? availability,
      now: now,
    );
  }

  group('Study task model', () {
    test('Valid task is accepted', () {
      expect(task().isValid, isTrue);
    });

    test('Zero study duration is invalid', () {
      expect(task(minutes: 0).isValid, isFalse);
    });

    test('Negative study duration is invalid', () {
      expect(task(minutes: -10).isValid, isFalse);
    });

    test('Excessive study duration is invalid', () {
      expect(task(minutes: 1441).isValid, isFalse);
    });

    test('Invalid difficulty is rejected', () {
      expect(task(difficulty: 4).isValid, isFalse);
    });

    test('Self prerequisite is invalid', () {
      expect(task(prerequisites: ['task1']).isValid, isFalse);
    });

    test('Recovery duration follows difficulty', () {
      expect(task(difficulty: 1).recoveryMinutes, 5);
      expect(task(difficulty: 2).recoveryMinutes, 10);
      expect(task(difficulty: 3).recoveryMinutes, 15);
    });

    test('Task serialization preserves values', () {
      final original = task(
        minutes: 90,
        difficulty: 3,
        prerequisites: ['previous'],
      );

      final restored = StudyTask.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.courseCode, original.courseCode);
      expect(restored.deadline, original.deadline);
      expect(restored.estimatedMinutes, 90);
      expect(restored.difficulty, 3);
      expect(restored.prerequisiteIds, ['previous']);
    });
  });

  group('Study planner scheduling', () {
    test('Empty task list produces empty plan', () {
      final plan = generate([]);

      expect(plan.blocks, isEmpty);
      expect(plan.unscheduled, isEmpty);
      expect(plan.completedTasks, 0);
    });

    test('Single task is scheduled successfully', () {
      final plan = generate([task()]);

      expect(plan.completedTasks, 1);
      expect(plan.unscheduled, isEmpty);
      expect(plan.totalStudyMinutes, 60);
    });

    test('Study blocks never exceed 50 minutes', () {
      final plan = generate([task(minutes: 150)]);

      final studyBlocks = plan.blocks.where((block) => !block.isBreak);

      expect(studyBlocks.length, 3);

      for (final block in studyBlocks) {
        expect(block.durationMinutes, lessThanOrEqualTo(50));
      }
    });

    test('High difficulty includes recovery breaks', () {
      final plan = generate([task(minutes: 100, difficulty: 3)]);

      expect(plan.totalStudyMinutes, 100);
      expect(plan.totalBreakMinutes, 30);
    });

    test('Multiple tasks do not overlap', () {
      final plan = generate([
        task(id: 'a', minutes: 90),
        task(id: 'b', minutes: 120),
        task(id: 'c', minutes: 60),
      ]);

      expect(plan.completedTasks, 3);
      expect(plan.hasOverlaps, isFalse);
    });

    test('Study blocks remain within availability', () {
      final plan = generate([task(minutes: 120)]);

      for (final block in plan.blocks) {
        expect(block.start.isBefore(at(9)), isFalse);
        expect(block.end.isAfter(at(18)), isFalse);
      }
    });

    test('Study blocks respect deadlines', () {
      final deadline = at(12);

      final plan = generate([task(minutes: 90, deadline: deadline)]);

      expect(plan.completedTasks, 1);

      for (final block in plan.blocks) {
        expect(block.end.isAfter(deadline), isFalse);
      }
    });

    test('Prerequisites are completed first', () {
      final plan = generate([
        task(id: 'advanced', prerequisites: ['basic']),
        task(id: 'basic'),
      ]);

      expect(plan.completedTasks, 2);

      final basic = plan.blocks
          .where((b) => b.taskId == 'basic' && !b.isBreak)
          .toList();

      final advanced = plan.blocks
          .where((b) => b.taskId == 'advanced' && !b.isBreak)
          .toList();

      expect(advanced.first.start.isBefore(basic.last.end), isFalse);
    });

    test('Missing prerequisite is reported', () {
      final plan = generate([
        task(prerequisites: ['missing']),
      ]);

      expect(plan.completedTasks, 0);
      expect(plan.unscheduled.length, 1);
      expect(plan.unscheduled.first.reason, contains('Missing prerequisite'));
    });

    test('Circular prerequisites are reported', () {
      final plan = generate([
        task(id: 'a', prerequisites: ['b']),
        task(id: 'b', prerequisites: ['a']),
      ]);

      expect(plan.completedTasks, 0);
      expect(plan.unscheduled.length, 2);
    });

    test('Expired deadline is rejected', () {
      final plan = generate([task(deadline: at(7))]);

      expect(plan.completedTasks, 0);
      expect(plan.unscheduled.first.reason, contains('Deadline'));
    });

    test('No availability produces unscheduled task', () {
      final plan = generate([task()], windows: []);

      expect(plan.completedTasks, 0);
      expect(plan.unscheduled.length, 1);
    });

    test('Insufficient time does not allocate partial task', () {
      final plan = generate(
        [task(minutes: 120)],
        windows: [AvailabilityWindow(start: at(9), end: at(10))],
      );

      expect(plan.completedTasks, 0);
      expect(plan.blocks, isEmpty);
      expect(plan.unscheduled.length, 1);
    });

    test('Overlapping availability windows are merged', () {
      final plan = generate(
        [task(minutes: 150)],
        windows: [
          AvailabilityWindow(start: at(9), end: at(11)),
          AvailabilityWindow(start: at(10), end: at(12)),
        ],
      );

      expect(plan.completedTasks, 1);
      expect(plan.hasOverlaps, isFalse);
    });

    test('Past availability is excluded', () {
      final plan = generate(
        [task(minutes: 30)],
        windows: [AvailabilityWindow(start: at(6), end: at(10))],
      );

      expect(plan.completedTasks, 1);

      for (final block in plan.blocks) {
        expect(block.start.isBefore(now), isFalse);
      }
    });

    test('Duplicate task identifiers are rejected', () {
      final plan = generate([task(id: 'duplicate'), task(id: 'duplicate')]);

      expect(plan.completedTasks, 0);
      expect(plan.unscheduled.length, 2);
    });

    test('Exact study and recovery duration fits', () {
      final plan = generate(
        [task(minutes: 50, difficulty: 2)],
        windows: [AvailabilityWindow(start: at(9), end: at(10))],
      );

      expect(plan.completedTasks, 1);
      expect(plan.totalStudyMinutes, 50);
      expect(plan.totalBreakMinutes, 10);
    });
  });

  group('Algorithm comparison', () {
    test('Optimized completion is not worse than baseline', () {
      final comparison = planner.compare(
        tasks: [
          task(id: 'a', minutes: 120),
          task(id: 'b', minutes: 60),
          task(id: 'c', minutes: 90),
        ],
        availability: availability,
        now: now,
      );

      expect(
        comparison.optimized.completedTasks,
        greaterThanOrEqualTo(comparison.baseline.completedTasks),
      );
    });

    test('Optimized schedule contains no overlaps', () {
      final comparison = planner.compare(
        tasks: [
          task(id: 'a', minutes: 120),
          task(id: 'b', minutes: 90),
        ],
        availability: availability,
        now: now,
      );

      expect(comparison.optimized.hasOverlaps, isFalse);
    });

    test('Shortest task strategy improves constrained case', () {
      final comparison = planner.compare(
        tasks: [
          task(id: 'long', minutes: 100, difficulty: 1, deadline: at(11)),
          task(id: 'short1', minutes: 40, difficulty: 1, deadline: at(12)),
          task(id: 'short2', minutes: 40, difficulty: 1, deadline: at(12)),
        ],
        availability: [AvailabilityWindow(start: at(9), end: at(11))],
        now: now,
      );

      expect(comparison.baseline.completedTasks, 1);
      expect(comparison.optimized.completedTasks, 2);
      expect(comparison.optimized.hasOverlaps, isFalse);
    });
  });
}
