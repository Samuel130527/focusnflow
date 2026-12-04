import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OccupancyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<bool> isOperator() async {
    final user = _auth.currentUser;

    if (user == null) return false;

    final document = await _firestore
        .collection('room_operators')
        .doc(user.uid)
        .get();

    final data = document.data();

    return document.exists &&
        data?['enabled'] == true &&
        data?['role'] == 'occupancy_operator';
  }

  Future<void> updateOccupancy(String roomId, int change) async {
    if (change != 1 && change != -1) {
      throw Exception('Invalid occupancy change.');
    }

    if (!await isOperator()) {
      throw Exception('Operator permission required.');
    }

    final roomRef = _firestore.collection('study_rooms').doc(roomId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(roomRef);

      if (!snapshot.exists) {
        throw Exception('Study room not found.');
      }

      final data = snapshot.data()!;

      if (data['isActive'] != true) {
        throw Exception('Study room is unavailable.');
      }

      final capacity = data['capacity'];
      final occupied = data['occupied'];

      if (capacity is! int ||
          occupied is! int ||
          capacity <= 0 ||
          occupied < 0 ||
          occupied > capacity) {
        throw Exception('Invalid occupancy data.');
      }

      final updatedAt = data['updatedAt'];

      if (updatedAt is! Timestamp) {
        throw Exception('Occupancy must be verified first.');
      }

      final age = DateTime.now().difference(updatedAt.toDate());

      if (age.isNegative || age > const Duration(minutes: 15)) {
        throw Exception('Occupancy data is stale.');
      }

      final newOccupancy = occupied + change;

      if (newOccupancy > capacity) {
        throw Exception('Study room is full.');
      }

      if (newOccupancy < 0) {
        throw Exception('Study room is already empty.');
      }

      transaction.update(roomRef, {
        'occupied': newOccupancy,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
