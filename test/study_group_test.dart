import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/study_group.dart';

StudyGroup makeGroup({
  List<String> members = const ['owner'],
  int maxMembers = 6,
  int? memberCount,
  bool isActive = true,
}) {
  return StudyGroup(
    id: 'test_group',
    name: 'Cybersecurity Study Group',
    courseCode: 'CSC6222',
    description: 'Automated testing group',
    ownerId: 'owner',
    memberIds: members,
    maxMembers: maxMembers,
    memberCount: memberCount ?? members.length,
    isActive: isActive,
  );
}

void main() {
  group('StudyGroup model tests', () {
    test('New group has valid membership', () {
      final group = makeGroup();

      expect(group.hasValidMembership, isTrue);
    });

    test('New group has five available slots', () {
      final group = makeGroup();

      expect(group.availableSlots, 5);
    });

    test('Owner is recognized correctly', () {
      final group = makeGroup();

      expect(group.isOwner('owner'), isTrue);
      expect(group.isOwner('student2'), isFalse);
    });

    test('Existing member is recognized', () {
      final group = makeGroup(members: ['owner', 'student2']);

      expect(group.isMember('student2'), isTrue);
    });

    test('New student can join an open group', () {
      final group = makeGroup();

      expect(group.canJoin('student2'), isTrue);
    });

    test('Existing member cannot join twice', () {
      final group = makeGroup(members: ['owner', 'student2']);

      expect(group.canJoin('student2'), isFalse);
    });

    test('Full group blocks new members', () {
      final group = makeGroup(members: ['owner', 'student2'], maxMembers: 2);

      expect(group.isFull, isTrue);
      expect(group.availableSlots, 0);
      expect(group.canJoin('student3'), isFalse);
      expect(group.status, 'Full');
    });

    test('Inactive group blocks new members', () {
      final group = makeGroup(isActive: false);

      expect(group.canJoin('student2'), isFalse);
      expect(group.status, 'Inactive');
    });

    test('Duplicate member IDs are invalid', () {
      final group = makeGroup(members: ['owner', 'student2', 'student2']);

      expect(group.hasValidMembership, isFalse);
      expect(group.canJoin('student3'), isFalse);
    });

    test('Incorrect membership count is invalid', () {
      final group = makeGroup(memberCount: 4);

      expect(group.hasValidMembership, isFalse);
      expect(group.status, 'Unavailable');
    });

    test('Group exceeding capacity is invalid', () {
      final group = makeGroup(
        members: ['owner', 'student2', 'student3'],
        maxMembers: 2,
      );

      expect(group.hasValidMembership, isFalse);
      expect(group.availableSlots, 0);
    });

    test('Group without its owner is invalid', () {
      final group = makeGroup(members: ['student2']);

      expect(group.hasValidMembership, isFalse);
    });

    test('Capacity below minimum is invalid', () {
      final group = makeGroup(maxMembers: 1);

      expect(group.hasValidMembership, isFalse);
    });

    test('Capacity above maximum is invalid', () {
      final group = makeGroup(maxMembers: 21);

      expect(group.hasValidMembership, isFalse);
    });

    test('Empty user ID cannot join', () {
      final group = makeGroup();

      expect(group.canJoin(''), isFalse);
    });

    test('Valid group displays Open status', () {
      final group = makeGroup();

      expect(group.status, 'Open');
    });
  });
}
