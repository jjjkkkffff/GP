class Course {
  final String id;
  final String name;
  final String code;
  final List<String> groups; // Available groups e.g., ['A', 'B']

  final List<String> departmentIds; // Empty = General

  Course({
    required this.id,
    required this.name,
    required this.code,
    required this.groups,
    this.departmentIds = const [],
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    List<String> deps = [];
    if (json['department_ids'] != null) {
      deps = List<String>.from(json['department_ids'].map((x) => x.toString()));
    } else if (json['department_id'] != null) {
      deps = [json['department_id'].toString()];
    }

    return Course(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      code: json['code'] ?? '',
      groups: List<String>.from(json['groups'] ?? []),
      departmentIds: deps,
    );
  }
}
