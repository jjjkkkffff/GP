class Admin {
  final String? id;
  final String email;
  final String name;
  final String role; // 'super_admin' or 'admin'
  final String? collegeId;

  Admin({
    this.id,
    required this.email,
    required this.name,
    this.role = 'admin',
    this.collegeId,
  });

  factory Admin.fromJson(Map<String, dynamic> json) {
    return Admin(
      id: json['id']?.toString(),
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? 'admin',
      collegeId: json['college_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email, 
      'name': name, 
      'role': role,
      if (collegeId != null) 'college_id': collegeId,
    };
  }

  bool get isSuperAdmin => role == 'super_admin';
}
