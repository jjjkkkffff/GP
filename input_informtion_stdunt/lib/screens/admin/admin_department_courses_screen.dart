import 'package:flutter/material.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';
import 'package:input_informtion_stdunt/models/course_model.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_course_editor_screen.dart';

class AdminDepartmentCoursesScreen extends StatefulWidget {
  final dynamic departmentId;
  final String departmentName;
  final dynamic collegeId;
  final String collegeName;

  const AdminDepartmentCoursesScreen({
    super.key,
    required this.departmentId,
    required this.departmentName,
    required this.collegeId,
    required this.collegeName,
  });

  @override
  State<AdminDepartmentCoursesScreen> createState() =>
      _AdminDepartmentCoursesScreenState();
}

class _AdminDepartmentCoursesScreenState
    extends State<AdminDepartmentCoursesScreen> {
  List<Course> _courses = [];
  Map<String, String> _departmentNames = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCourses();
  }

  Future<void> _fetchCourses() async {
    setState(() => _isLoading = true);
    try {
      if (widget.departmentId == 'shared_courses') {
        final depts = await FirebaseService.getDepartments(widget.collegeId.toString());
        _departmentNames = { for (var d in depts) d['id']: d['name'] };
      }

      final data = await FirebaseService.getCoursesForDepartment(
        widget.departmentId.toString(),
        widget.collegeId.toString(),
      );
      setState(() {
        _courses = data.map((json) => Course.fromJson(json)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطأ في تحميل المواد: $e')));
      }
    }
  }

  Future<void> _showAddEditCourseDialog({Course? course}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminCourseEditorScreen(
          course: course,
          preselectedDepartmentId: widget.departmentId,
          collegeId: widget.collegeId,
        ),
      ),
    );
    if (result == true) {
      _fetchCourses();
    }
  }

  Future<void> _deleteCourse(String courseId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذه المادة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        // Delete schedules first
        final lecQuery = await FirebaseService.db
            .collection('lecture_schedules')
            .where('course_id', isEqualTo: courseId)
            .get();
        for (var doc in lecQuery.docs) {
          await doc.reference.delete();
        }

        final examQuery = await FirebaseService.db
            .collection('exam_schedules')
            .where('course_id', isEqualTo: courseId)
            .get();
        for (var doc in examQuery.docs) {
          await doc.reference.delete();
        }

        // Then delete the course
        await FirebaseService.db
            .collection('courses')
            .doc(courseId)
            .delete();

        _fetchCourses();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('تم حذف المادة بنجاح')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('خطأ في الحذف: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('مواد ${widget.departmentName}'),
            Text(
              widget.collegeName,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditCourseDialog(),
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _courses.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.book_outlined, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد مواد في هذا القسم',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'اضغط على + لإضافة مادة جديدة',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _courses.length,
              itemBuilder: (context, index) {
                final course = _courses[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Colors.orange,
                      child: Icon(Icons.book, color: Colors.white),
                    ),
                    title: Text(
                      course.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الكود: ${course.code} | المجموعات: ${course.groups.join(', ')}'),
                        if (widget.departmentId == 'shared_courses' && course.departmentIds.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'مشتركة بين: ${course.departmentIds.map((id) => _departmentNames[id] ?? 'مجهول').join(' و ')}',
                              style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () =>
                              _showAddEditCourseDialog(course: course),
                          tooltip: 'تعديل',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteCourse(course.id),
                          tooltip: 'حذف',
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
