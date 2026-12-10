import 'dart:math';

import '../models/study_task.dart';
import '../models/study_plan.dart';

class StudyPlannerService {
  final int maxBlockMinutes;

  StudyPlannerService({this.maxBlockMinutes = 50}) {
    if (maxBlockMinutes < 15 || maxBlockMinutes > 90) {
      throw ArgumentError(
        'Study block duration must be between '
        '15 and 90 minutes.',
      );
    }
  }

  PlannerComparison compare({
    required List<StudyTask> tasks,
    required List<AvailabilityWindow> availability,
    required DateTime now,
  }) {
    final baseline = generate(
      tasks: tasks,
      availability: availability,
      now: now,
      optimized: false,
    );

    final candidates = [
      generate(
        tasks: tasks,
        availability: availability,
        now: now,
        optimized: true,
      ),
      generate(
        tasks: tasks,
        availability: availability,
        now: now,
        optimized: true,
        shortestFirst: true,
      ),
      baseline,
    ];

    candidates.sort((a, b) {
      final completed = b.completedTasks.compareTo(a.completedTasks);

      if (completed != 0) return completed;

      final peak = a.peakDailyWorkload.compareTo(b.peakDailyWorkload);

      if (peak != 0) return peak;

      return a.workloadImbalance.compareTo(b.workloadImbalance);
    });

    final best = candidates.first;

    return PlannerComparison(
      baseline: baseline,
      optimized: StudyPlan(
        algorithm: 'Constraint-based heuristic',
        blocks: best.blocks,
        unscheduled: best.unscheduled,
        totalTasks: best.totalTasks,
      ),
    );
  }

  List<AvailabilityWindow> _normalizeAvailability(
    List<AvailabilityWindow> windows,
    DateTime now,
  ) {
    final sorted =
        windows
            .where((window) => window.isValid && window.end.isAfter(now))
            .map(
              (window) => AvailabilityWindow(
                start: window.start.isBefore(now) ? now : window.start,
                end: window.end,
              ),
            )
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));

    final merged = <AvailabilityWindow>[];

    for (final window in sorted) {
      if (merged.isEmpty || window.start.isAfter(merged.last.end)) {
        merged.add(window);
      } else {
        final previous = merged.removeLast();

        merged.add(
          AvailabilityWindow(
            start: previous.start,
            end: window.end.isAfter(previous.end) ? window.end : previous.end,
          ),
        );
      }
    }

    return merged;
  }

  StudyPlan generate({
    required List<StudyTask> tasks,
    required List<AvailabilityWindow> availability,
    required DateTime now,
    bool optimized = true,
    bool shortestFirst = false,
  }) {
    final windows = _normalizeAvailability(availability, now);

    var free = [...windows];

    final blocks = <StudyBlock>[];
    final unscheduled = <UnscheduledTask>[];
    final pending = <StudyTask>[];

    final completedAt = <String, DateTime>{};

    final counts = <String, int>{};

    for (final task in tasks) {
      counts[task.id] = (counts[task.id] ?? 0) + 1;
    }

    final knownIds = tasks.map((task) => task.id).toSet();

    for (final task in tasks) {
      String? reason;

      if (!task.isValid) {
        reason = 'Invalid task requirements.';
      } else if (counts[task.id] != 1) {
        reason = 'Duplicate task identifier.';
      } else if (!task.deadline.isAfter(now)) {
        reason = 'Deadline has already passed.';
      } else if (task.prerequisiteIds.any((id) => !knownIds.contains(id))) {
        reason = 'Missing prerequisite task.';
      }

      if (reason != null) {
        unscheduled.add(UnscheduledTask(task: task, reason: reason));
      } else {
        pending.add(task);
      }
    }

    while (pending.isNotEmpty) {
      final eligible = pending
          .where((task) => task.prerequisiteIds.every(completedAt.containsKey))
          .toList();

      if (eligible.isEmpty) {
        for (final task in pending) {
          unscheduled.add(
            UnscheduledTask(
              task: task,
              reason: 'Circular or unsatisfied prerequisite.',
            ),
          );
        }

        break;
      }

      eligible.sort((a, b) {
        if (optimized) {
          if (shortestFirst) {
            final effort = a.estimatedMinutes.compareTo(b.estimatedMinutes);

            if (effort != 0) return effort;
          } else {
            final slackA =
                a.deadline.difference(now).inMinutes -
                a.estimatedMinutes -
                a.recoveryMinutes;

            final slackB =
                b.deadline.difference(now).inMinutes -
                b.estimatedMinutes -
                b.recoveryMinutes;

            final urgency = slackA.compareTo(slackB);

            if (urgency != 0) return urgency;
          }
        }

        final deadline = a.deadline.compareTo(b.deadline);

        if (deadline != 0) return deadline;

        return a.id.compareTo(b.id);
      });

      final task = eligible.first;
      pending.remove(task);

      DateTime earliest = now;

      for (final prerequisite in task.prerequisiteIds) {
        final finished = completedAt[prerequisite]!;

        if (finished.isAfter(earliest)) {
          earliest = finished;
        }
      }

      // Use temporary allocations so incomplete tasks
      // do not consume availability.
      final trialFree = [...free];
      final trialBlocks = <StudyBlock>[];

      int remaining = task.estimatedMinutes;
      DateTime? finishedAt;

      while (remaining > 0) {
        int selectedIndex = -1;
        DateTime? selectedStart;
        int selectedMinutes = 0;

        for (int i = 0; i < trialFree.length; i++) {
          final window = trialFree[i];

          final start = window.start.isBefore(earliest)
              ? earliest
              : window.start;

          final limit = window.end.isBefore(task.deadline)
              ? window.end
              : task.deadline;

          final available =
              limit.difference(start).inMinutes - task.recoveryMinutes;

          if (available <= 0) continue;

          final minutes = min(remaining, min(maxBlockMinutes, available));

          if (minutes <= 0) continue;

          selectedIndex = i;
          selectedStart = start;
          selectedMinutes = minutes;

          break;
        }

        if (selectedIndex == -1 || selectedStart == null) {
          break;
        }

        final window = trialFree.removeAt(selectedIndex);

        final studyEnd = selectedStart.add(Duration(minutes: selectedMinutes));

        final recoveryEnd = studyEnd.add(
          Duration(minutes: task.recoveryMinutes),
        );

        trialBlocks.add(
          StudyBlock(
            taskId: task.id,
            title: task.title,
            courseCode: task.courseCode,
            start: selectedStart,
            end: studyEnd,
            difficulty: task.difficulty,
          ),
        );

        trialBlocks.add(
          StudyBlock(
            taskId: task.id,
            title: 'Recovery break',
            courseCode: task.courseCode,
            start: studyEnd,
            end: recoveryEnd,
            isBreak: true,
          ),
        );

        if (selectedStart.isAfter(window.start)) {
          trialFree.add(
            AvailabilityWindow(start: window.start, end: selectedStart),
          );
        }

        if (window.end.isAfter(recoveryEnd)) {
          trialFree.add(
            AvailabilityWindow(start: recoveryEnd, end: window.end),
          );
        }

        trialFree.sort((a, b) => a.start.compareTo(b.start));

        remaining -= selectedMinutes;
        finishedAt = studyEnd;
        earliest = recoveryEnd;
      }

      if (remaining == 0 && finishedAt != null) {
        blocks.addAll(trialBlocks);
        free = trialFree;
        completedAt[task.id] = finishedAt;
      } else {
        unscheduled.add(
          UnscheduledTask(
            task: task,
            reason: 'Insufficient available time before deadline.',
          ),
        );
      }
    }

    blocks.sort((a, b) => a.start.compareTo(b.start));

    return StudyPlan(
      algorithm: optimized
          ? 'Constraint-based heuristic'
          : 'Deadline-first baseline',
      blocks: blocks,
      unscheduled: unscheduled,
      totalTasks: tasks.length,
    );
  }
}
