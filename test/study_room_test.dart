import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/study_room.dart';

StudyRoom createRoom({
  int capacity = 8,
  int? occupied = 3,
  bool isActive = true,
  DateTime? updatedAt,
}) {
  return StudyRoom(
    id: 'test_room',
    name: 'Test Study Room',
    location: 'Library',
    capacity: capacity,
    occupied: occupied,
    amenities: ['Wi-Fi', 'Whiteboard'],
    isActive: isActive,
    updatedAt: updatedAt ?? DateTime.now(),
  );
}

void main() {
  group('Study Room Occupancy Tests', () {
    test('Available room status', () {
      final room = createRoom(occupied: 3);
      expect(room.status, 'Available');
    });

    test('Available seats calculation', () {
      final room = createRoom(occupied: 3);
      expect(room.availableSeats, 5);
    });

    test('Almost full room status', () {
      final room = createRoom(occupied: 7);
      expect(room.status, 'Almost Full');
    });

    test('Full room status', () {
      final room = createRoom(occupied: 8);
      expect(room.status, 'Full');
      expect(room.availableSeats, 0);
    });

    test('Unavailable room status', () {
      final room = createRoom(isActive: false);
      expect(room.status, 'Unavailable');
    });

    test('Unknown occupancy status', () {
      final room = createRoom(occupied: null);
      expect(room.status, 'Unknown');
    });

    test('Stale occupancy status', () {
      final room = createRoom(
        updatedAt: DateTime.now().subtract(const Duration(minutes: 20)),
      );
      expect(room.status, 'Stale');
    });

    test('Occupancy cannot exceed capacity', () {
      final room = createRoom(occupied: 10);
      expect(room.availableSeats, isNull);
      expect(room.status, 'Unknown');
    });

    test('Negative occupancy is invalid', () {
      final room = createRoom(occupied: -1);
      expect(room.status, 'Unknown');
    });

    test('Zero capacity is invalid', () {
      final room = createRoom(capacity: 0);
      expect(room.status, 'Unknown');
    });

    test('Future timestamp is invalid', () {
      final room = createRoom(
        updatedAt: DateTime.now().add(const Duration(minutes: 5)),
      );
      expect(room.status, 'Unknown');
    });

    test('80 percent occupancy is almost full', () {
      final room = createRoom(capacity: 10, occupied: 8);
      expect(room.status, 'Almost Full');
    });
  });
}
