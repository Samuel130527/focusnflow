import 'study_task.dart';

class AvailabilityWindow {
  final DateTime start;
  final DateTime end;

  const AvailabilityWindow({required this.start, required this.end});

  bool get isValid => end.isAfter(start);
}

class StudyBlock {
  final String taskId;
  final String title;
  final String courseCode;
  final DateTime start;
  final DateTime end;
  final int difficulty;
  final bool isBreak;

  const StudyBlock({
    required this.taskId,
    required this.title,
    required this.courseCode,
    required this.start,
    required this.end,
    this.difficulty = 1,
    this.isBreak = false,
  });

  int get durationMinutes => end.difference(start).inMinutes;
}

class UnscheduledTask {
  final StudyTask task;
  final String reason;

  const UnscheduledTask({required this.task, required this.reason});
}

class StudyPlan {
  final String algorithm;
  final List<StudyBlock> blocks;
  final List<UnscheduledTask> unscheduled;
  final int totalTasks;

  const StudyPlan({
    required this.algorithm,
    required this.blocks,
    required this.unscheduled,
    required this.totalTasks,
  });

  int get completedTasks => totalTasks - unscheduled.length;

  int get deadlineRisks => unscheduled.length;

  double get completionRate =>
      totalTasks == 0 ? 1.0 : completedTasks / totalTasks;

  int get totalStudyMinutes => blocks
      .where((block) => !block.isBreak)
      .fold(0, (sum, block) => sum + block.durationMinutes);

  int get totalBreakMinutes => blocks
      .where((block) => block.isBreak)
      .fold(0, (sum, block) => sum + block.durationMinutes);

  Map<String, int> get dailyWorkload {
    final result = <String, int>{};

    for (final block in blocks) {
      if (block.isBreak) continue;

      final date = block.start.toIso8601String().split('T').first;

      result[date] = (result[date] ?? 0) + block.durationMinutes;
    }

    return result;
  }

  int get peakDailyWorkload {
    final values = dailyWorkload.values;

    if (values.isEmpty) return 0;

    return values.reduce((a, b) => a > b ? a : b);
  }

  double get workloadImbalance {
    final values = dailyWorkload.values.toList();

    if (values.length < 2) return 0;

    final average = values.reduce((a, b) => a + b) / values.length;

    return values
            .map((value) => (value - average).abs())
            .reduce((a, b) => a + b) /
        values.length;
  }

  bool get hasOverlaps {
    final sorted = [...blocks]..sort((a, b) => a.start.compareTo(b.start));

    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i].start.isBefore(sorted[i - 1].end)) {
        return true;
      }
    }

    return false;
  }
}

class PlannerComparison {
  final StudyPlan baseline;
  final StudyPlan optimized;

  const PlannerComparison({required this.baseline, required this.optimized});
}
