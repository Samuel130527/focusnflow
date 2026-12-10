import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/study_task.dart';
import 'package:focusnflow/models/study_plan.dart';
import 'package:focusnflow/services/study_planner_service.dart';
import 'package:focusnflow/services/resource_recommendation_service.dart';

void main() {
  final now = DateTime(2026, 12, 10, 9);

  StudyTask task({
    int difficulty = 2,
    String resource = '',
    List<String> prerequisites = const [],
  }) {
    return StudyTask(
      id: 'task1',
      title: 'Cybersecurity Exam',
      courseCode: 'CSC6222',
      deadline: now.add(const Duration(hours: 8)),
      estimatedMinutes: 120,
      difficulty: difficulty,
      resource: resource,
      prerequisiteIds: prerequisites,
    );
  }

  final availability = [
    AvailabilityWindow(start: now, end: now.add(const Duration(hours: 8))),
  ];

  group('Personalized study duration', () {
    test('Default duration is 50 minutes', () {
      expect(StudyPlannerService().maxBlockMinutes, 50);
    });

    test('Supports minimum duration', () {
      expect(StudyPlannerService(maxBlockMinutes: 15).maxBlockMinutes, 15);
    });

    test('Supports maximum duration', () {
      expect(StudyPlannerService(maxBlockMinutes: 90).maxBlockMinutes, 90);
    });

    test('Rejects duration below minimum', () {
      expect(
        () => StudyPlannerService(maxBlockMinutes: 10),
        throwsArgumentError,
      );
    });

    test('Rejects duration above maximum', () {
      expect(
        () => StudyPlannerService(maxBlockMinutes: 100),
        throwsArgumentError,
      );
    });

    test('Generated blocks respect preference', () {
      final plan = StudyPlannerService(maxBlockMinutes: 25)
          .generate(tasks: [task()], availability: availability, now: now);

      final blocks = plan.blocks.where((block) => !block.isBreak);

      expect(plan.completedTasks, 1);
      expect(plan.totalStudyMinutes, 120);

      expect(blocks.every((block) => block.durationMinutes <= 25), isTrue);

      expect(plan.hasOverlaps, isFalse);
    });
  });

  group('Personalized resource recommendations', () {
    test('Includes assigned course resource', () {
      final result = ResourceRecommendationService.recommend(
        task: task(resource: 'Chapter 5'),
        preference: 'Mixed',
      );

      expect(result, contains('Assigned resource: Chapter 5'));
    });

    test('Visual preference suggests diagrams', () {
      final result = ResourceRecommendationService.recommend(
        task: task(),
        preference: 'Visual',
      );

      expect(result.any((item) => item.contains('diagrams')), isTrue);
    });

    test('Reading preference suggests notes', () {
      final result = ResourceRecommendationService.recommend(
        task: task(),
        preference: 'Reading',
      );

      expect(result.any((item) => item.contains('course notes')), isTrue);
    });

    test('Practice preference suggests exercises', () {
      final result = ResourceRecommendationService.recommend(
        task: task(),
        preference: 'Practice',
      );

      expect(result.any((item) => item.contains('practice questions')), isTrue);
    });

    test('Hard tasks receive complex topic guidance', () {
      final result = ResourceRecommendationService.recommend(
        task: task(difficulty: 3),
        preference: 'Mixed',
      );

      expect(result.any((item) => item.contains('smaller sections')), isTrue);
    });

    test('Prerequisites receive completion guidance', () {
      final result = ResourceRecommendationService.recommend(
        task: task(prerequisites: ['task0']),
        preference: 'Mixed',
      );

      expect(result.any((item) => item.contains('prerequisite tasks')), isTrue);
    });
  });
}
