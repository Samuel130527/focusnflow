class StudyTask {
  final String id;
  final String title;
  final String courseCode;
  final DateTime deadline;
  final int estimatedMinutes;
  final int difficulty;
  final List<String> prerequisiteIds;
  final String resource;

  const StudyTask({
    required this.id,
    required this.title,
    required this.courseCode,
    required this.deadline,
    required this.estimatedMinutes,
    this.difficulty = 2,
    this.prerequisiteIds = const [],
    this.resource = '',
  });

  bool get isValid =>
      id.trim().isNotEmpty &&
      title.trim().isNotEmpty &&
      courseCode.trim().isNotEmpty &&
      estimatedMinutes > 0 &&
      estimatedMinutes <= 1440 &&
      difficulty >= 1 &&
      difficulty <= 3 &&
      !prerequisiteIds.contains(id);

  int get recoveryMinutes {
    switch (difficulty) {
      case 3:
        return 15;
      case 2:
        return 10;
      default:
        return 5;
    }
  }

  String get difficultyLabel {
    switch (difficulty) {
      case 3:
        return 'High';
      case 2:
        return 'Medium';
      default:
        return 'Low';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'courseCode': courseCode,
      'deadline': deadline.millisecondsSinceEpoch,
      'estimatedMinutes': estimatedMinutes,
      'difficulty': difficulty,
      'prerequisiteIds': prerequisiteIds,
      'resource': resource,
    };
  }

  factory StudyTask.fromMap(Map<String, dynamic> data) {
    return StudyTask(
      id: data['id'] as String,
      title: data['title'] as String,
      courseCode: data['courseCode'] as String,
      deadline: DateTime.fromMillisecondsSinceEpoch(data['deadline'] as int),
      estimatedMinutes: data['estimatedMinutes'] as int,
      difficulty: data['difficulty'] as int? ?? 2,
      prerequisiteIds: List<String>.from(data['prerequisiteIds'] ?? []),
      resource: data['resource'] as String? ?? '',
    );
  }
}
