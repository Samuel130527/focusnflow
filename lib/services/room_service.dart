import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_room.dart';

class RoomService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<StudyRoom>> watchRooms() {
    return _firestore.collection('study_rooms').snapshots().map((snapshot) {
      final rooms = snapshot.docs.map(StudyRoom.fromFirestore).toList();

      rooms.sort((a, b) => a.name.compareTo(b.name));

      return rooms;
    });
  }

  Stream<StudyRoom?> watchRoom(String roomId) {
    return _firestore.collection('study_rooms').doc(roomId).snapshots().map((
      document,
    ) {
      if (!document.exists) return null;

      return StudyRoom.fromFirestore(document);
    });
  }
}
