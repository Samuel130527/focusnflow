import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_resource.dart';

import 'dart:async';

import 'analytics_service.dart';

class StorageService {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  String get currentUserId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in first.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _resources(String groupId) {
    return _firestore
        .collection('study_groups')
        .doc(groupId)
        .collection('resources');
  }

  Reference _fileReference(
    String groupId,
    String uploaderId,
    String resourceId,
  ) {
    return FirebaseStorage.instance.ref(
      'study_resources/$groupId/$uploaderId/$resourceId',
    );
  }

  Stream<List<StudyResource>> watchResources(String groupId) {
    return _resources(groupId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(StudyResource.fromFirestore).toList(),
        );
  }

  Future<void> uploadResource({
    required String groupId,
    required String name,
    required Uint8List bytes,
    required void Function(double) onProgress,
  }) async {
    final uid = currentUserId;

    if (!StudyResource.isValidFile(name, bytes.length)) {
      throw Exception(
        'Choose a supported file smaller than or equal to 10 MB.',
      );
    }

    final contentType = StudyResource.contentTypeFor(name)!;
    final document = _resources(groupId).doc();

    final reference = _fileReference(groupId, uid, document.id);

    final task = reference.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );

    final subscription = task.snapshotEvents.listen((snapshot) {
      if (snapshot.totalBytes > 0) {
        onProgress(snapshot.bytesTransferred / snapshot.totalBytes);
      }
    }, onError: (Object error) {});

    try {
      await task;

      try {
        await document.set({
          'name': name,
          'uploaderId': uid,
          'contentType': contentType,
          'size': bytes.length,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        try {
          await reference.delete();
        } catch (_) {
          // Best-effort cleanup of an incomplete upload.
        }

        rethrow;
      }

      unawaited(AnalyticsService.instance.logResourceUploaded());

      onProgress(1);
    } finally {
      await subscription.cancel();
    }
  }

  Future<Uint8List> downloadResource(
    String groupId,
    StudyResource resource,
  ) async {
    final bytes = await _fileReference(
      groupId,
      resource.uploaderId,
      resource.id,
    ).getData(StudyResource.maxFileSize);

    if (bytes == null) {
      throw Exception('Unable to download this resource.');
    }

    return bytes;
  }

  Future<void> deleteResource(String groupId, StudyResource resource) async {
    if (resource.uploaderId != currentUserId) {
      throw Exception('Only the uploader can delete this resource.');
    }

    try {
      await _fileReference(groupId, resource.uploaderId, resource.id).delete();
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') {
        rethrow;
      }
    }

    await _resources(groupId).doc(resource.id).delete();
  }
}
