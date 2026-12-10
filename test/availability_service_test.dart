import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/study_plan.dart';
import 'package:focusnflow/services/availability_service.dart';

void main() {
  DateTime time(int hour) => DateTime(2026, 12, 10, hour);

  AvailabilityWindow window(int start, int end) =>
      AvailabilityWindow(start: time(start), end: time(end));

  List<AvailabilityWindow> exclude(List<AvailabilityWindow> busy) {
    return AvailabilityService.excludeBusyPeriods(
      availability: [window(14, 18)],
      busyPeriods: busy,
    );
  }

  group('Availability conflict prevention', () {
    test('Preserves availability without conflicts', () {
      final result = exclude([]);

      expect(result.length, 1);
      expect(result.first.start, time(14));
      expect(result.first.end, time(18));
    });

    test('Splits availability around a session', () {
      final result = exclude([window(15, 16)]);

      expect(result.length, 2);
      expect(result[0].start, time(14));
      expect(result[0].end, time(15));
      expect(result[1].start, time(16));
      expect(result[1].end, time(18));
    });

    test('Removes fully occupied availability', () {
      final result = exclude([window(13, 19)]);

      expect(result, isEmpty);
    });

    test('Handles conflict at start boundary', () {
      final result = exclude([window(13, 15)]);

      expect(result.length, 1);
      expect(result.first.start, time(15));
      expect(result.first.end, time(18));
    });

    test('Handles conflict at end boundary', () {
      final result = exclude([window(17, 19)]);

      expect(result.length, 1);
      expect(result.first.start, time(14));
      expect(result.first.end, time(17));
    });

    test('Allows back-to-back sessions', () {
      final result = exclude([window(12, 14), window(18, 20)]);

      expect(result.length, 1);
      expect(result.first.start, time(14));
      expect(result.first.end, time(18));
    });

    test('Handles overlapping busy periods', () {
      final result = exclude([window(14, 16), window(15, 17)]);

      expect(result.length, 1);
      expect(result.first.start, time(17));
      expect(result.first.end, time(18));
    });

    test('Ignores invalid busy periods', () {
      final result = exclude([window(17, 15)]);

      expect(result.length, 1);
      expect(result.first.start, time(14));
      expect(result.first.end, time(18));
    });

    test('Handles duplicate busy periods', () {
      final result = exclude([window(15, 16), window(15, 16)]);

      expect(result.length, 2);
    });

    test('Handles empty availability', () {
      final result = AvailabilityService.excludeBusyPeriods(
        availability: [],
        busyPeriods: [window(15, 16)],
      );

      expect(result, isEmpty);
    });
  });
}
