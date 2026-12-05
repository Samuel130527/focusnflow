import 'package:cloud_firestore/cloud_firestore.dart';

class StudyGroup {
  final String id;
  final String name;
  final String courseCode;
  final String description;
  final String ownerId;
  final List<String> memberIds;
  final int maxMembers;
  final int memberCount;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StudyGroup({
    required this.id,
    required this.name,
    required this.courseCode,
    required this.description,
    required this.ownerId,
    required this.memberIds,
    required this.maxMembers,
    required this.memberCount,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  // Convert a Firestore document into a StudyGroup.
  factory StudyGroup.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};

    return StudyGroup(
      id: document.id,
      name: data['name'] as String? ?? '',
      courseCode: data['courseCode'] as String? ?? '',
      description: data['description'] as String? ?? '',
      ownerId: data['ownerId'] as String? ?? '',
      memberIds: List<String>.from(data['memberIds'] ?? []),
      maxMembers: data['maxMembers'] as int? ?? 0,
      memberCount: data['memberCount'] as int? ?? 0,
      isActive: data['isActive'] == true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  // Check whether membership data is consistent.
  bool get hasValidMembership {
    return maxMembers >= 2 &&
        maxMembers <= 20 &&
        ownerId.isNotEmpty &&
        memberIds.contains(ownerId) &&
        memberIds.toSet().length == memberIds.length &&
        memberCount == memberIds.length &&
        memberCount <= maxMembers;
  }

  // Check whether the group has reached capacity.
  bool get isFull {
    return memberCount >= maxMembers;
  }

  // Calculate the number of available membership slots.
  int get availableSlots {
    if (!hasValidMembership) return 0;

    return maxMembers - memberCount;
  }

  // Check whether a student belongs to this group.
  bool isMember(String userId) {
    return memberIds.contains(userId);
  }

  // Check whether a student owns this group.
  bool isOwner(String userId) {
    return ownerId == userId;
  }

  // Check whether a student can join.
  bool canJoin(String userId) {
    return userId.isNotEmpty &&
        isActive &&
        hasValidMembership &&
        !isFull &&
        !isMember(userId);
  }

  // Determine the current group status.
  String get status {
    if (!isActive) return 'Inactive';
    if (!hasValidMembership) return 'Unavailable';
    if (isFull) return 'Full';

    return 'Open';
  }
}
