import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:input_informtion_stdunt/models/student_model.dart';
import 'package:input_informtion_stdunt/models/course_model.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';

class CourseSelectionScreen extends StatefulWidget {
  final Student? student;

  const CourseSelectionScreen({super.key, this.student});

  @override
  State<CourseSelectionScreen> createState() => _CourseSelectionScreenState();
}

class _CourseSelectionScreenState extends State<CourseSelectionScreen> {
  List<Course> _availableCourses = [];
  bool _isLoading = true;

  final Map<String, String?> _selectedGroups = {}; // CourseID -> Group
  final Set<String> _selectedCourses = {};
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      final studentDeptId = widget.student?.departmentId;
      final studentCollegeId = widget.student?.collegeId;
      
      if (studentDeptId == null || studentCollegeId == null) {
        throw Exception('بيانات الطالب غير مكتملة');
      }

      final filteredData = await FirebaseService.getCoursesForDepartment(
        studentDeptId.toString(),
        studentCollegeId.toString(),
      );

      setState(() {
        _availableCourses = filteredData
            .map((json) => Course.fromJson(json))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading courses: $e')));
      }
      setState(() => _isLoading = false);
    }
  }

  void _toggleCourse(String courseId) {
    setState(() {
      if (_selectedCourses.contains(courseId)) {
        _selectedCourses.remove(courseId);
        _selectedGroups.remove(courseId);
      } else {
        _selectedCourses.add(courseId);
        _selectedGroups[courseId] = _availableCourses
            .firstWhere((c) => c.id == courseId)
            .groups
            .first;
      }
    });
  }

  Future<void> _submit() async {
    if (_selectedCourses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برجاء اختيار مقرر واحد على الأقل')),
      );
      return;
    }

    final student = widget.student;
    if (student?.id == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('خطأ في بيانات الطالب')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final currentSemester = await FirebaseService.getCurrentSemester();

      // Prepare registrations
      final registrations = _selectedCourses.map((courseId) {
        final reg = {
          'student_id': student!.id,
          'course_id': courseId,
          'selected_group': _selectedGroups[courseId],
        };
        if (currentSemester != null) {
          reg['semester'] = currentSemester;
        }
        return reg;
      }).toList();

      final batch = FirebaseService.db.batch();
      for (var reg in registrations) {
        batch.set(FirebaseService.db.collection('student_registrations').doc(), reg);
      }
      
      // Update student status to 'pending'
      batch.update(FirebaseService.db.collection('students').doc(student!.id), {
        'status': 'pending',
      });

      await batch.commit();

      if (mounted) {
        // Also update local copy for the next screen
        final updatedStudent = Student(
          id: student.id,
          name: student.name,
          studentId: student.studentId,
          collegeId: student.collegeId,
          departmentId: student.departmentId,
          photoUrl: student.photoUrl,
          status: 'pending',
          approvedSemester: student.approvedSemester,
          collegeName: student.collegeName,
          departmentName: student.departmentName,
        );
        context.go('/waiting_approval', extra: updatedStudent);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطأ في حفظ المقررات: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;

    if (student == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('خطأ')),
        body: const Center(
          child: Text('لم يتم العثور على بيانات الطالب. الرجاء تسجيل الدخول.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('اختيار المقررات')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Student Info Card
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Text(
                            'معلومات الطالب',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const Divider(),
                          ListTile(
                            leading: const Icon(Icons.person),
                            title: Text(student.name),
                            subtitle: Text(
                              'رقم القيد الجامعي: ${student.studentId}',
                            ),
                          ),
                          ListTile(
                            leading: const Icon(Icons.school),
                            title: Text(
                              student.collegeName ?? 'الكلية غير محددة',
                            ),
                            subtitle: Text(
                              student.departmentName ?? 'القسم غير محدد',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    'إضافة مقررات الفصل الدراسي الحالي',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  
                  // Search TextField
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'بحث عن مقرر (بالاسم أو الرمز)',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Warning Message
                  Card(
                    color: Colors.blue.shade50,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.blue.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blue.shade900),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'تنبيه: يجب أن تكون المواد والمجموعات المختارة مطابقة تماماً لنموذج تنزيل المواد للفصل الدراسي الحالي والمعتمد من قبل المشرف الأكاديمي.',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.blueGrey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Courses List
                  Builder(
                    builder: (context) {
                      final filteredList = _availableCourses.where((c) {
                        final searchLower = _searchQuery.toLowerCase();
                        return c.name.toLowerCase().contains(searchLower) ||
                               c.code.toLowerCase().contains(searchLower);
                      }).toList();

                      if (filteredList.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text('لم يتم العثور على مقررات مطابقة للبحث'),
                          ),
                        );
                      }

                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredList.length,
                        separatorBuilder: (context, index) => const Divider(),
                        itemBuilder: (context, index) {
                          final course = filteredList[index];
                          final isSelected = _selectedCourses.contains(course.id);

                      return Card(
                        color: isSelected ? Colors.blue[50] : null,
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            children: [
                              CheckboxListTile(
                                title: Text('${course.name} (${course.code})'),
                                value: isSelected,
                                onChanged: (val) => _toggleCourse(course.id),
                              ),
                              if (isSelected)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                  ),
                                  child: Row(
                                    children: [
                                      const Text('المجموعة: '),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: DropdownButton<String>(
                                          value: _selectedGroups[course.id],
                                          isExpanded: true,
                                          items: course.groups.map((g) {
                                            return DropdownMenuItem(
                                              value: g,
                                              child: Text('Group $g'),
                                            );
                                          }).toList(),
                                          onChanged: (val) {
                                            setState(() {
                                              _selectedGroups[course.id] = val;
                                            });
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 32),

                  ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.add_task),
                    label: const Text('إضافة', style: TextStyle(fontSize: 18)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: const Color(0xFF1E88E5),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
