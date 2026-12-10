import '../models/study_task.dart';

class ResourceRecommendationService {
  static List<String> recommend({
    required StudyTask task,
    required String preference,
  }) {
    final recommendations = <String>[];

    if (task.resource.trim().isNotEmpty) {
      recommendations.add('Assigned resource: ${task.resource.trim()}');
    }

    switch (preference) {
      case 'Visual':
        recommendations.add(
          'Create diagrams or concept maps '
          'for ${task.title}.',
        );
        break;

      case 'Reading':
        recommendations.add(
          'Review course notes and summarize '
          'the main concepts in your own words.',
        );
        break;

      case 'Practice':
        recommendations.add(
          'Complete practice questions, '
          'exercises or relevant lab activities.',
        );
        break;

      default:
        recommendations.add(
          'Combine course notes, practice '
          'questions and concept summaries.',
        );
    }

    switch (task.difficulty) {
      case 1:
        recommendations.add(
          'Use a short review and '
          'active-recall questions.',
        );
        break;

      case 2:
        recommendations.add(
          'Alternate concept review with '
          'practice exercises.',
        );
        break;

      case 3:
        recommendations.add(
          'Divide complex concepts into '
          'smaller sections and review '
          'worked examples.',
        );
        break;
    }

    if (task.prerequisiteIds.isNotEmpty) {
      recommendations.add(
        'Complete prerequisite tasks '
        'before beginning this topic.',
      );
    }

    return recommendations;
  }
}
