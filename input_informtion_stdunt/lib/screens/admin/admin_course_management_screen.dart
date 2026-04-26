import 'package:flutter/material.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';
import 'package:input_informtion_stdunt/models/course_model.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_course_editor_screen.dart';

class AdminCourseManagementScreen extends StatefulWidget {
  const AdminCourseManagementScreen({super.key});

  @override
  State<AdminCourseManagementScreen> createState() =>
      _AdminCourseManagementScreenState();
}

class _AdminCourseManagementScreenState
    extends State<AdminCourseManagementScreen> {
  List<Course> _courses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCourses();
  }

  Future<void> _fetchCourses() async {
    try {
      final query = await FirebaseService.db.collection('courses').get();
      final data = query.docs.map((d) {
        final map = d.data();
        map['id'] = d.id;
        return map;
      }).toList();
      setState(() {
        _courses = data.map((json) => Course.fromJson(json)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showAddEditCourseDialog({Course? course}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminCourseEditorScreen(course: course),
      ),
    );

    if (result == true) {
      _fetchCourses();
    }
  }

  Future<void> _deleteCourse(String id) async {
    try {
      await FirebaseService.db.collection('courses').doc(id).delete();
      setState(() {
        _courses.removeWhere((c) => c.id == id);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة المقررات'),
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
          ? const Center(
              child: Text(
                'لا توجد مواد دراسية\nاضغط على + لإضافة مادة جديدة',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _courses.length,
              itemBuilder: (context, index) {
                final course = _courses[index];
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.orange.withValues(alpha: 0.2),
                      child: const Icon(Icons.book, color: Colors.orange),
                    ),
                    title: Text(
                      course.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Text(
                      'الكود: ${course.code} • المجموعات: ${course.groups.join(", ")}',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          tooltip: 'تعديل',
                          onPressed: () =>
                              _showAddEditCourseDialog(course: course),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          tooltip: 'حذف',
                          onPressed: () => _deleteCourse(course.id),
                        ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'الجداول (للمشرفين فقط):',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            // Here we would list the schedules fetched from `lecture_schedules` table
                            // For now, static text or a future implementation to fetch details
                            const Text('- محاضرة: الأحد 08:00 - القاعة أ'),
                            const Text(
                              '- امتحان: 2025-06-15 09:00 - القاعة الرئيسية',
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () =>
                                  _showAddEditCourseDialog(course: course),
                              icon: const Icon(Icons.edit_calendar),
                              label: const Text('تعديل المقرر والجداول'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
