import '../models/study_plan.dart';

class AvailabilityService {
  static List<AvailabilityWindow> excludeBusyPeriods({
    required List<AvailabilityWindow> availability,
    required List<AvailabilityWindow> busyPeriods,
  }) {
    var free = availability.where((window) => window.isValid).toList();

    for (final busy in busyPeriods) {
      if (!busy.isValid) continue;

      final updated = <AvailabilityWindow>[];

      for (final window in free) {
        final overlaps =
            busy.start.isBefore(window.end) && busy.end.isAfter(window.start);

        if (!overlaps) {
          updated.add(window);
          continue;
        }

        if (busy.start.isAfter(window.start)) {
          updated.add(AvailabilityWindow(start: window.start, end: busy.start));
        }

        if (busy.end.isBefore(window.end)) {
          updated.add(AvailabilityWindow(start: busy.end, end: window.end));
        }
      }

      free = updated;
    }

    free.sort((a, b) => a.start.compareTo(b.start));

    return free;
  }
}
