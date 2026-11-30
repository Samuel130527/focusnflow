class StudentProfile {
  final String uid;
  final String fullName;
  final String email;
  final String degreeProgram;
  final String academicLevel;
  final List<String> courses;
  final String availability;
  final String contactPreference;

  const StudentProfile({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.degreeProgram,
    required this.academicLevel,
    required this.courses,
    required this.availability,
    required this.contactPreference,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'degreeProgram': degreeProgram,
      'academicLevel': academicLevel,
      'courses': courses,
      'availability': availability,
      'contactPreference': contactPreference,
    };
  }

  factory StudentProfile.fromMap(Map<String, dynamic> map) {
    return StudentProfile(
      uid: map['uid'] ?? '',
      fullName: map['fullName'] ?? '',
      email: map['email'] ?? '',
      degreeProgram: map['degreeProgram'] ?? '',
      academicLevel: map['academicLevel'] ?? 'Graduate',
      courses: List<String>.from(map['courses'] ?? []),
      availability: map['availability'] ?? '',
      contactPreference: map['contactPreference'] ?? 'In-app messaging',
    );
  }
}
