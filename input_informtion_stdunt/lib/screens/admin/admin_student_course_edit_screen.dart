import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:input_informtion_stdunt/models/student_model.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';

class AdminStudentCourseEditScreen extends StatefulWidget {
  final Student student;

  const AdminStudentCourseEditScreen({super.key, required this.student});

  @override
  State<AdminStudentCourseEditScreen> createState() => _AdminStudentCourseEditScreenState();
}

class _AdminStudentCourseEditScreenState extends State<AdminStudentCourseEditScreen> {
  bool _isLoading = true;
  bool _isSaving = false;

  List<Map<String, dynamic>> _availableCourses = [];
  Map<String, String?> _selectedCoursesWithGroups = {}; 
  
  late TextEditingController _nameController;
  late TextEditingController _studentIdController;
  late TextEditingController _academicEmailController;
  String? _selectedStudentType;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.student.name);
    _studentIdController = TextEditingController(text: widget.student.studentId);
    _academicEmailController = TextEditingController(text: widget.student.academicEmail);
    _selectedStudentType = widget.student.studentType;
    _fetchData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _studentIdController.dispose();
    _academicEmailController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      // 1. Fetch available courses for the student's department
      final courses = await FirebaseService.getCoursesForDepartment(
        widget.student.departmentId,
        widget.student.collegeId,
      );

      // 2. Fetch student's currently registered courses and groups
      final regQuery = await FirebaseService.db
          .collection('student_registrations')
          .where('student_id', isEqualTo: widget.student.id)
          .get();

      final currentCourseGroups = <String, String?>{};
      for (var doc in regQuery.docs) {
        final data = doc.data();
        currentCourseGroups[data['course_id'] as String] = data['selected_group'] as String?;
      }

      setState(() {
        _availableCourses = courses;
        _selectedCoursesWithGroups = currentCourseGroups;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحميل البيانات: $e')),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    try {
      final batch = FirebaseService.db.batch();

      // 1. Update Student Basic Info
      final studentRef = FirebaseService.db.collection('students').doc(widget.student.id);
      batch.update(studentRef, {
        'name': _nameController.text.trim(),
        'student_id': _studentIdController.text.trim(),
        'academic_email': _academicEmailController.text.trim(),
        if (_selectedStudentType != null) 'student_type': _selectedStudentType,
      });

      // 2. Find and Delete existing registrations
      final regQuery = await FirebaseService.db
          .collection('student_registrations')
          .where('student_id', isEqualTo: widget.student.id)
          .get();

      for (var doc in regQuery.docs) {
        batch.delete(doc.reference);
      }

      // 3. Add new ones with groups
      for (final entry in _selectedCoursesWithGroups.entries) {
        final courseId = entry.key;
        final groupId = entry.value;

        final newDoc = FirebaseService.db.collection('student_registrations').doc();
        batch.set(newDoc, {
          'student_id': widget.student.id,
          'course_id': courseId,
          'selected_group': groupId,
          'registration_date': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تعديل بيانات الطالب والمواد بنجاح')),
        );
        Navigator.pop(context); // Go back to student list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ أثناء الحفظ: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('تعديل ملف وتفاصيل: ${widget.student.name}'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('المعلومات الأساسية بالطالب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'الاسم', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _studentIdController,
                    decoration: const InputDecoration(labelText: 'رقم القيد', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _academicEmailController,
                    decoration: const InputDecoration(labelText: 'البريد الأكاديمي', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: 'نوع القيد', border: OutlineInputBorder()),
                    initialValue: _selectedStudentType,
                    items: const [
                      DropdownMenuItem(value: 'نظامي', child: Text('نظامي')),
                      DropdownMenuItem(value: 'انتساب', child: Text('انتساب')),
                    ],
                    onChanged: (val) => setState(() => _selectedStudentType = val),
                  ),

                  const SizedBox(height: 24),
                  const Divider(thickness: 2),
                  const SizedBox(height: 16),

                  const Text('تثبيت المقررات والمجموعات الدراسية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    'اختر المواد والمجموعة التي ترغب بتثبيتها للطالب (تم تحديد ${_selectedCoursesWithGroups.length} مادة).',
                    style: const TextStyle(fontSize: 14, color: Colors.blueGrey),
                  ),
                  const SizedBox(height: 16),

                  if (_availableCourses.isEmpty)
                    const Center(child: Text('لا توجد مواد متاحة في هذا القسم'))
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _availableCourses.length,
                      itemBuilder: (context, index) {
                        final course = _availableCourses[index];
                        final courseId = course['id'] as String;
                        final isSelected = _selectedCoursesWithGroups.containsKey(courseId);
                        final selectedGroup = _selectedCoursesWithGroups[courseId];
                        
                        final List<dynamic> rawGroups = course['groups'] ?? [];
                        final List<String> groupsList = rawGroups.map((e) => e.toString()).toList();

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: CheckboxListTile(
                            title: Text(course['name'] ?? 'بدون اسم'),
                            subtitle: isSelected && groupsList.isNotEmpty
                                ? Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (course['description'] != null) Text(course['description']),
                                      DropdownButton<String>(
                                        hint: const Text('المجموعة (لم يحدد)'),
                                        value: groupsList.contains(selectedGroup) ? selectedGroup : null,
                                        isExpanded: true,
                                        items: groupsList.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                                        onChanged: (val) {
                                          setState(() => _selectedCoursesWithGroups[courseId] = val);
                                        },
                                      ),
                                    ],
                                  )
                                : (course['description'] != null ? Text(course['description']) : null),
                            value: isSelected,
                            onChanged: (bool? value) {
                              setState(() {
                                if (value == true) {
                                  // Default select first group if any 
                                  _selectedCoursesWithGroups[courseId] = groupsList.isNotEmpty ? groupsList.first : null;
                                } else {
                                  _selectedCoursesWithGroups.remove(courseId);
                                }
                              });
                            },
                          ),
                        );
                      },
                    ),

                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveChanges,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: _isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('حفظ التعديلات', style: TextStyle(fontSize: 18)),
                  ),
                ],
              ),
            ),
    );
  }
}
