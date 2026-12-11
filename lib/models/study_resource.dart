import 'package:cloud_firestore/cloud_firestore.dart';

class StudyResource {
  final String id;
  final String name;
  final String uploaderId;
  final String contentType;
  final int size;
  final DateTime? createdAt;

  static const int maxFileSize = 10 * 1024 * 1024;

  const StudyResource({
    required this.id,
    required this.name,
    required this.uploaderId,
    required this.contentType,
    required this.size,
    this.createdAt,
  });

  static String? contentTypeFor(String name) {
    final extension = name.split('.').last.toLowerCase();

    switch (extension) {
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return null;
    }
  }

  static bool isValidFile(String name, int size) {
    return name.trim().isNotEmpty &&
        name.contains('.') &&
        name.length <= 255 &&
        size > 0 &&
        size <= maxFileSize &&
        contentTypeFor(name) != null;
  }

  bool get isPdf => contentType == 'application/pdf';

  bool get isImage => contentType.startsWith('image/');

  String get formattedSize {
    if (size < 1024) return '$size B';

    if (size < 1024 * 1024) {
      return '${(size / 1024).toStringAsFixed(1)} KB';
    }

    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  factory StudyResource.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};
    final timestamp = data['createdAt'];

    return StudyResource(
      id: document.id,
      name: data['name'] as String? ?? '',
      uploaderId: data['uploaderId'] as String? ?? '',
      contentType: data['contentType'] as String? ?? '',
      size: data['size'] as int? ?? 0,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }
}
