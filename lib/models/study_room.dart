import 'package:cloud_firestore/cloud_firestore.dart';

class StudyRoom {
  final String id;
  final String name;
  final String location;
  final int capacity;
  final int? occupied;
  final List<String> amenities;
  final bool isActive;
  final DateTime? updatedAt;

  const StudyRoom({
    required this.id,
    required this.name,
    required this.location,
    required this.capacity,
    required this.occupied,
    required this.amenities,
    required this.isActive,
    required this.updatedAt,
  });

  int? get availableSeats {
    if (occupied == null ||
        capacity <= 0 ||
        occupied! < 0 ||
        occupied! > capacity) {
      return null;
    }

    return capacity - occupied!;
  }

  String get status {
    if (!isActive) return 'Unavailable';

    if (availableSeats == null || updatedAt == null) {
      return 'Unknown';
    }

    final age = DateTime.now().difference(updatedAt!);

    if (age.isNegative) return 'Unknown';

    if (age > const Duration(minutes: 15)) {
      return 'Stale';
    }

    if (occupied! >= capacity) return 'Full';

    if (occupied! / capacity >= 0.8) {
      return 'Almost Full';
    }

    return 'Available';
  }

  factory StudyRoom.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return StudyRoom(
      id: doc.id,
      name: data['name'] ?? '',
      location: data['location'] ?? '',
      capacity: data['capacity'] ?? 0,
      occupied: data['occupied'] as int?,
      amenities: List<String>.from(data['amenities'] ?? []),
      isActive: data['isActive'] == true,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
