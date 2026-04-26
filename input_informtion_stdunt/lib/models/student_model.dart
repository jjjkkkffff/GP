class Student {
  final String? id; // Database ID
  final String name;
  final String studentId; // Unique University ID
  final String collegeId;
  final String departmentId;
  final String? photoUrl;
  final String status; // 'pending', 'approved', 'rejected', 'needs_registration'
  final String? approvedSemester; // Tracks the last semester the student was approved for
  final String? academicEmail;
  final String? studentType; // 'نظامي' or 'انتساب'

  // Display helpers (names instead of IDs, if we had them)
  final String? collegeName;
  final String? departmentName;

  Student({
    this.id,
    required this.name,
    required this.studentId,
    required this.collegeId,
    required this.departmentId,
    this.photoUrl,
    this.status = 'pending',
    this.approvedSemester,
    this.academicEmail,
    this.studentType,
    this.collegeName,
    this.departmentName,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'student_id': studentId,
      'college_id': collegeId,
      'department_id': departmentId,
      'photo_url': photoUrl,
      'status': status,
      'approved_semester': approvedSemester,
      'academic_email': academicEmail,
      'student_type': studentType,
    };
  }

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id']?.toString(),
      name: json['name'] ?? '',
      studentId: json['student_id'] ?? '',
      collegeId: json['college_id']?.toString() ?? '',
      departmentId: json['department_id']?.toString() ?? '',
      photoUrl: json['photo_url'],
      status: json['status'] ?? 'pending',
      approvedSemester: json['approved_semester'],
      academicEmail: json['academic_email'],
      studentType: json['student_type'],
    );
  }
}
