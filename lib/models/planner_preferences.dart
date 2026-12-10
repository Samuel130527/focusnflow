class PlannerPreferences {
  final int preferredStudyMinutes;
  final String learningPreference;
  final int availableFromMinutes;
  final int availableUntilMinutes;
  final int planningDays;

  const PlannerPreferences({
    this.preferredStudyMinutes = 50,
    this.learningPreference = 'Mixed',
    this.availableFromMinutes = 840,
    this.availableUntilMinutes = 1080,
    this.planningDays = 7,
  });

  static const supportedPreferences = [
    'Mixed',
    'Visual',
    'Reading',
    'Practice',
  ];

  bool get isValid =>
      preferredStudyMinutes >= 15 &&
      preferredStudyMinutes <= 90 &&
      supportedPreferences.contains(learningPreference) &&
      availableFromMinutes >= 0 &&
      availableFromMinutes < 1440 &&
      availableUntilMinutes >= 0 &&
      availableUntilMinutes < 1440 &&
      availableUntilMinutes > availableFromMinutes &&
      planningDays >= 1 &&
      planningDays <= 14;

  Map<String, dynamic> toMap() {
    return {
      'preferredStudyMinutes': preferredStudyMinutes,
      'learningPreference': learningPreference,
      'availableFromMinutes': availableFromMinutes,
      'availableUntilMinutes': availableUntilMinutes,
      'planningDays': planningDays,
    };
  }

  factory PlannerPreferences.fromMap(Map<String, dynamic> data) {
    final preferences = PlannerPreferences(
      preferredStudyMinutes: data['preferredStudyMinutes'] is int
          ? data['preferredStudyMinutes'] as int
          : 50,
      learningPreference: data['learningPreference'] is String
          ? data['learningPreference'] as String
          : 'Mixed',
      availableFromMinutes: data['availableFromMinutes'] is int
          ? data['availableFromMinutes'] as int
          : 840,
      availableUntilMinutes: data['availableUntilMinutes'] is int
          ? data['availableUntilMinutes'] as int
          : 1080,
      planningDays: data['planningDays'] is int
          ? data['planningDays'] as int
          : 7,
    );

    if (!preferences.isValid) {
      throw const FormatException('Invalid saved planner preferences.');
    }

    return preferences;
  }
}
