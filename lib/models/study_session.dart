import 'package:cloud_firestore/cloud_firestore.dart';

class StudySession {
  final String id;
  final String groupId;
  final String title;
  final String description;
  final String location;
  final String organizerId;
  final DateTime startTime;
  final DateTime endTime;
  final List<String> participantIds;
  final List<String> acceptedIds;
  final List<String> declinedIds;
  final String status;
  final int revision;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StudySession({
    required this.id,
    required this.groupId,
    required this.title,
    required this.description,
    required this.location,
    required this.organizerId,
    required this.startTime,
    required this.endTime,
    required this.participantIds,
    required this.acceptedIds,
    required this.declinedIds,
    required this.status,
    this.revision = 1,
    this.createdAt,
    this.updatedAt,
  });

  factory StudySession.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;

    return StudySession(
      id: document.id,
      groupId: data['groupId'] as String,
      title: data['title'] as String,
      description: data['description'] as String? ?? '',
      location: data['location'] as String? ?? '',
      organizerId: data['organizerId'] as String,
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: (data['endTime'] as Timestamp).toDate(),
      participantIds: List<String>.from(data['participantIds'] ?? []),
      acceptedIds: List<String>.from(data['acceptedIds'] ?? []),
      declinedIds: List<String>.from(data['declinedIds'] ?? []),
      status: data['status'] as String? ?? 'proposed',
      revision: data['revision'] as int? ?? 1,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Duration get duration => endTime.difference(startTime);

  int get durationMinutes => duration.inMinutes;

  bool get hasValidTimeRange => endTime.isAfter(startTime);

  bool get isProposed => status == 'proposed';

  bool get isConfirmed => status == 'confirmed';

  bool get isCancelled => status == 'cancelled';

  bool get isCompleted => status == 'completed';

  bool get isActive => isProposed || isConfirmed;

  bool get isUpcoming => isActive && startTime.isAfter(DateTime.now());

  bool isOrganizer(String userId) => organizerId == userId;

  bool isParticipant(String userId) => participantIds.contains(userId);

  bool hasAccepted(String userId) => acceptedIds.contains(userId);

  bool hasDeclined(String userId) => declinedIds.contains(userId);

  bool hasPendingResponse(String userId) {
    return isParticipant(userId) &&
        !hasAccepted(userId) &&
        !hasDeclined(userId);
  }

  int get pendingCount =>
      participantIds.where((id) => hasPendingResponse(id)).length;

  bool get allParticipantsAccepted =>
      participantIds.isNotEmpty &&
      participantIds.every((id) => hasAccepted(id));

  bool overlapsWith(DateTime otherStart, DateTime otherEnd) {
    if (!hasValidTimeRange || !otherEnd.isAfter(otherStart)) {
      return false;
    }

    return startTime.isBefore(otherEnd) && endTime.isAfter(otherStart);
  }

  static bool isValidDuration(DateTime start, DateTime end) {
    final duration = end.difference(start);

    return duration >= const Duration(minutes: 15) &&
        duration <= const Duration(hours: 4);
  }
}
