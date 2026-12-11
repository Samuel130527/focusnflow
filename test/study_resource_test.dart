import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/study_resource.dart';

void main() {
  group('StudyResource content types', () {
    test('Recognizes PDF files', () {
      expect(StudyResource.contentTypeFor('notes.pdf'), 'application/pdf');
    });

    test('Recognizes JPG files', () {
      expect(StudyResource.contentTypeFor('photo.jpg'), 'image/jpeg');
    });

    test('Recognizes JPEG files', () {
      expect(StudyResource.contentTypeFor('photo.jpeg'), 'image/jpeg');
    });

    test('Recognizes PNG files', () {
      expect(StudyResource.contentTypeFor('diagram.png'), 'image/png');
    });

    test('Recognizes WebP files', () {
      expect(StudyResource.contentTypeFor('diagram.webp'), 'image/webp');
    });

    test('Handles uppercase extensions', () {
      expect(StudyResource.contentTypeFor('NOTES.PDF'), 'application/pdf');
    });
  });

  group('StudyResource file validation', () {
    test('Accepts valid PDF', () {
      expect(StudyResource.isValidFile('notes.pdf', 1024), isTrue);
    });

    test('Accepts valid image', () {
      expect(StudyResource.isValidFile('diagram.png', 2048), isTrue);
    });

    test('Rejects unsupported executable', () {
      expect(StudyResource.isValidFile('program.exe', 1024), isFalse);
    });

    test('Rejects unsupported text file', () {
      expect(StudyResource.isValidFile('notes.txt', 1024), isFalse);
    });

    test('Rejects empty filename', () {
      expect(StudyResource.isValidFile('', 1024), isFalse);
    });

    test('Rejects missing extension', () {
      expect(StudyResource.isValidFile('notes', 1024), isFalse);
    });

    test('Rejects empty file', () {
      expect(StudyResource.isValidFile('notes.pdf', 0), isFalse);
    });

    test('Rejects negative file size', () {
      expect(StudyResource.isValidFile('notes.pdf', -1), isFalse);
    });

    test('Accepts exact 10 MB boundary', () {
      expect(StudyResource.isValidFile('notes.pdf', 10 * 1024 * 1024), isTrue);
    });

    test('Rejects file exceeding 10 MB', () {
      expect(
        StudyResource.isValidFile('notes.pdf', 10 * 1024 * 1024 + 1),
        isFalse,
      );
    });

    test('Rejects excessively long filename', () {
      final name = '${List.filled(256, 'a').join()}.pdf';

      expect(StudyResource.isValidFile(name, 1024), isFalse);
    });
  });
}
