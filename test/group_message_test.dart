import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/group_message.dart';

GroupMessage makeMessage({
  String senderId = 'student1',
  String text = 'Hello everyone',
  bool isDeleted = false,
  bool hasPendingWrites = false,
  DateTime? createdAt,
}) {
  return GroupMessage(
    id: 'message1',
    senderId: senderId,
    senderName: 'Student 1',
    text: text,
    isDeleted: isDeleted,
    hasPendingWrites: hasPendingWrites,
    createdAt: createdAt,
  );
}

void main() {
  group('GroupMessage model tests', () {
    test('Valid message is accepted', () {
      expect(GroupMessage.isValidText('Hello'), isTrue);
    });

    test('Empty message is rejected', () {
      expect(GroupMessage.isValidText(''), isFalse);
    });

    test('Whitespace-only message is rejected', () {
      expect(GroupMessage.isValidText('   '), isFalse);
    });

    test('Message with 1000 characters is accepted', () {
      expect(GroupMessage.isValidText('a' * 1000), isTrue);
    });

    test('Message exceeding 1000 characters is rejected', () {
      expect(GroupMessage.isValidText('a' * 1001), isFalse);
    });

    test('Message validation trims whitespace', () {
      expect(GroupMessage.isValidText('  Hello  '), isTrue);
    });

    test('Correct sender is recognized', () {
      final message = makeMessage();
      expect(message.isSentBy('student1'), isTrue);
    });

    test('Different sender is rejected', () {
      final message = makeMessage();
      expect(message.isSentBy('student2'), isFalse);
    });

    test('Empty user ID is rejected', () {
      final message = makeMessage();
      expect(message.isSentBy(''), isFalse);
    });

    test('Sender can delete own message', () {
      final message = makeMessage();
      expect(message.canDelete('student1'), isTrue);
    });

    test('Other students cannot delete message', () {
      final message = makeMessage();
      expect(message.canDelete('student2'), isFalse);
    });

    test('Deleted message cannot be deleted again', () {
      final message = makeMessage(isDeleted: true);
      expect(message.canDelete('student1'), isFalse);
    });

    test('Normal message displays original text', () {
      final message = makeMessage();
      expect(message.displayText, 'Hello everyone');
    });

    test('Deleted message displays placeholder', () {
      final message = makeMessage(isDeleted: true);
      expect(message.displayText, 'This message was deleted.');
    });

    test('Unconfirmed write is pending', () {
      final message = makeMessage(
        hasPendingWrites: true,
        createdAt: DateTime(2026, 12, 5),
      );
      expect(message.isPending, isTrue);
    });

    test('Missing timestamp indicates pending message', () {
      final message = makeMessage();
      expect(message.isPending, isTrue);
    });

    test('Confirmed message is not pending', () {
      final message = makeMessage(createdAt: DateTime(2026, 12, 5));
      expect(message.isPending, isFalse);
    });
  });
}
