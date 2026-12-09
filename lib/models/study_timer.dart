import 'package:cloud_firestore/cloud_firestore.dart';

class StudyTimer {
  final String status;
  final String phase;
  final int studyMinutes;
  final int breakMinutes;
  final int remainingSeconds;
  final DateTime? endsAt;

  const StudyTimer({
    this.status = 'idle',
    this.phase = 'study',
    this.studyMinutes = 25,
    this.breakMinutes = 5,
    this.remainingSeconds = 1500,
    this.endsAt,
  });

  factory StudyTimer.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      return const StudyTimer();
    }

    return StudyTimer(
      status: data['status'] as String? ?? 'idle',
      phase: data['phase'] as String? ?? 'study',
      studyMinutes: data['studyMinutes'] as int? ?? 25,
      breakMinutes: data['breakMinutes'] as int? ?? 5,
      remainingSeconds: data['remainingSeconds'] as int? ?? 1500,
      endsAt: (data['endsAt'] as Timestamp?)?.toDate(),
    );
  }

  bool get isRunning => status == 'running';

  bool get isPaused => status == 'paused';

  bool get isStudyPhase => phase == 'study';

  int get totalSeconds => (isStudyPhase ? studyMinutes : breakMinutes) * 60;

  int remainingAt(DateTime now) {
    if (isRunning && endsAt != null) {
      final milliseconds = endsAt!.difference(now).inMilliseconds;

      return (milliseconds / 1000).ceil().clamp(0, totalSeconds).toInt();
    }

    return remainingSeconds.clamp(0, totalSeconds).toInt();
  }

  bool isCompletedAt(DateTime now) {
    return isRunning && remainingAt(now) == 0;
  }

  double progressAt(DateTime now) {
    if (totalSeconds <= 0) return 0;

    return (1 - remainingAt(now) / totalSeconds).clamp(0.0, 1.0).toDouble();
  }

  String formattedTime(DateTime now) {
    final remaining = remainingAt(now);

    final minutes = (remaining ~/ 60).toString().padLeft(2, '0');

    final seconds = (remaining % 60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }
}
