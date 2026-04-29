import 'package:flutter/material.dart';
import 'package:input_informtion_stdunt/models/course_model.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';

class AdminCourseEditorScreen extends StatefulWidget {
  final Course? course;
  final dynamic preselectedDepartmentId;
  final dynamic collegeId; // Add collegeId to filter departments
  const AdminCourseEditorScreen({
    super.key,
    this.course,
    this.preselectedDepartmentId,
    this.collegeId,
  });

  @override
  State<AdminCourseEditorScreen> createState() =>
      _AdminCourseEditorScreenState();
}

class _AdminCourseEditorScreenState extends State<AdminCourseEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _codeCtrl;
  late TextEditingController _groupsCtrl;

  // Buildings for dropdown
  List<Map<String, dynamic>> _buildings = [];
  // Departments list
  List<Map<String, dynamic>> _departments = [];
  Set<String> _selectedDepartmentIds = {};

  // Schedules Data
  // Lecture: {day: String, start: TimeOfDay, end: TimeOfDay, building_id: int}
  List<Map<String, dynamic>> _lectures = [];
  // Exam: {date: DateTime, start: TimeOfDay, building_id: int}
  List<Map<String, dynamic>> _exams = [];

  bool _isLoading = false;

  final List<String> _days = [
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.course?.name ?? '');
    _codeCtrl = TextEditingController(text: widget.course?.code ?? '');
    _groupsCtrl = TextEditingController(
      text: widget.course?.groups.join(',') ?? '',
    );
    _selectedDepartmentIds = Set<String>.from(widget.course?.departmentIds ?? []);
    if (widget.preselectedDepartmentId != null && widget.preselectedDepartmentId != 'shared_courses') {
      _selectedDepartmentIds.add(widget.preselectedDepartmentId.toString());
    }

    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    // Fetch Buildings & Departments
    final bQuery = await FirebaseService.db.collection('buildings').get();
    
    // Only fetch departments for this college, if a collegeId is provided
    final dQuery = widget.collegeId != null 
        ? await FirebaseService.db.collection('departments').where('college_id', isEqualTo: widget.collegeId.toString()).get()
        : await FirebaseService.db.collection('departments').get();

    _buildings = bQuery.docs.map((d) { final m = d.data(); m['id'] = d.id; return m; }).toList();
    _departments = dQuery.docs.map((d) { final m = d.data(); m['id'] = d.id; return m; }).toList();

    // If editing, fetch existing schedules
    if (widget.course != null) {
      final lQuery = await FirebaseService.db
          .collection('lecture_schedules')
          .where('course_id', isEqualTo: widget.course!.id)
          .get();
      final lData = lQuery.docs.map((d) { final m = d.data(); m['id'] = d.id; return m; }).toList();

      final eQuery = await FirebaseService.db
          .collection('exam_schedules')
          .where('course_id', isEqualTo: widget.course!.id)
          .get();
      final eData = eQuery.docs.map((d) { final m = d.data(); m['id'] = d.id; return m; }).toList();

      // Parse into local state (simplified for prototype)
      // Real app needs careful Type conversions
      _lectures = List<Map<String, dynamic>>.from(lData)
          .map(
            (l) => {
              'day': l['day_of_week'],
              'group': l['group_name'] ?? 'الجميع',
              'start': _parseTime(l['start_time']),
              'end': _parseTime(l['end_time']),
              'building_id': l['building_id'],
            },
          )
          .toList();

      _exams = List<Map<String, dynamic>>.from(eData)
          .map(
            (e) => {
              'date': DateTime.parse(e['exam_date']),
              'group': e['group_name'] ?? 'الجميع',
              'start': _parseTime(e['start_time']),
              'end': e['end_time'] != null ? _parseTime(e['end_time']) : TimeOfDay(hour: (_parseTime(e['start_time']).hour + 2) % 24, minute: _parseTime(e['start_time']).minute),
              'building_id': e['building_id'],
            },
          )
          .toList();
    }

    setState(() => _isLoading = false);
  }

  TimeOfDay _parseTime(String t) {
    final parts = t.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m:00';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final groups = _groupsCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      Map<String, dynamic> courseData = {
        'name': _nameCtrl.text,
        'code': _codeCtrl.text,
        'groups': groups,
        'department_ids': _selectedDepartmentIds.toList(),
      };

      String courseId;
      if (widget.course != null) {
        await FirebaseService.db
            .collection('courses')
            .doc(widget.course!.id)
            .update(courseData);
        courseId = widget.course!.id;
        // Delete old schedules to replace
        final lQuery = await FirebaseService.db.collection('lecture_schedules').where('course_id', isEqualTo: courseId).get();
        for (var doc in lQuery.docs) { await doc.reference.delete(); }
        
        final eQuery = await FirebaseService.db.collection('exam_schedules').where('course_id', isEqualTo: courseId).get();
        for (var doc in eQuery.docs) { await doc.reference.delete(); }
      } else {
        final docRef = await FirebaseService.db
            .collection('courses')
            .add(courseData);
        courseId = docRef.id;
      }

      // Insert new schedules
      if (_lectures.isNotEmpty) {
        final lInserts = _lectures
            .map(
              (l) => {
                'course_id': courseId,
                'group_name': l['group'],
                'day_of_week': l['day'],
                'start_time': _formatTime(l['start']),
                'end_time': _formatTime(l['end']),
                'building_id': l['building_id'],
              },
            )
            .toList();
        var batch = FirebaseService.db.batch();
        for (var insert in lInserts) {
           batch.set(FirebaseService.db.collection('lecture_schedules').doc(), insert);
        }
        await batch.commit();
      }

      if (_exams.isNotEmpty) {
        final eInserts = _exams
            .map(
              (e) => {
                'course_id': courseId,
                'group_name': e['group'],
                'exam_date': e['date'].toIso8601String().split('T')[0],
                'start_time': _formatTime(e['start']),
                'end_time': _formatTime(e['end']),
                'building_id': e['building_id'],
              },
            )
            .toList();
        var batch = FirebaseService.db.batch();
        for (var insert in eInserts) {
           batch.set(FirebaseService.db.collection('exam_schedules').doc(), insert);
        }
        await batch.commit();
      }

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم الحفظ بنجاح')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course == null ? 'إضافة مقرر' : 'تعديل مقرر'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'اسم المقرر'),
                    validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _codeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'رمز المقرر (Code)',
                    ),
                    validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _groupsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'المجموعات (مفصولة بفاصلة)',
                      hintText: 'A, B, C',
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text('الأقسام (اتركه فارغاً لجعله مقررًا عامًا):', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 4.0,
                    children: _departments.map((d) {
                      final id = d['id'].toString();
                      final isSelected = _selectedDepartmentIds.contains(id);
                      return FilterChip(
                        label: Text(d['name']),
                        selected: isSelected,
                        onSelected: (bool selected) {
                          setState(() {
                            if (selected) {
                              _selectedDepartmentIds.add(id);
                            } else {
                              _selectedDepartmentIds.remove(id);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),

                  const Divider(height: 32),

                  // Lectures
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'جدول المحاضرات',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle),
                        onPressed: _addLecture,
                      ),
                    ],
                  ),
                  ..._lectures.asMap().entries.map((entry) {
                    final i = entry.key;
                    final l = entry.value;
                    return Card(
                      color: Colors.blue[50],
                      child: ListTile(
                        title: Text(
                          '[${l['group']}] ${l['day']} | ${_formatTimeOfDay(l['start'])} - ${_formatTimeOfDay(l['end'])}',
                        ),
                        subtitle: Text(_getBuildingName(l['building_id'])),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () =>
                              setState(() => _lectures.removeAt(i)),
                        ),
                      ),
                    );
                  }),

                  const Divider(height: 32),

                  // Exams
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'جدول الامتحانات',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle),
                        onPressed: _addExam,
                      ),
                    ],
                  ),
                  ..._exams.asMap().entries.map((entry) {
                    final i = entry.key;
                    final e = entry.value;
                    return Card(
                      color: Colors.orange[50],
                      child: ListTile(
                        title: Text(
                          '[${e['group']}] ${e['date'].toString().split(' ')[0]} | ${_formatTimeOfDay(e['start'])} - ${_formatTimeOfDay(e['end'])}',
                        ),
                        subtitle: Text(_getBuildingName(e['building_id'])),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => setState(() => _exams.removeAt(i)),
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('حفظ'),
                  ),
                ],
              ),
            ),
    );
  }

  String _getBuildingName(dynamic id) {
    if (id == null) return 'بدون قاعة';
    final b = _buildings.firstWhere(
      (element) => element['id'] == id,
      orElse: () => {'name': 'غير معروف'},
    );
    return b['name'];
  }

  String _formatTimeOfDay(TimeOfDay t) {
    return '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
  }

  bool _isValidDuration(TimeOfDay start, TimeOfDay end) {
    int startMins = start.hour * 60 + start.minute;
    int endMins = end.hour * 60 + end.minute;
    if (endMins < startMins) endMins += 24 * 60; // Handle midnight crossing
    return (endMins - startMins) >= 120;
  }

  void _addLecture() {
    String selectedDay = _days.first;
    TimeOfDay start = const TimeOfDay(hour: 8, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 10, minute: 0);
    dynamic buildingId;

    final groups = _groupsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final availableGroups = ['الجميع', ...groups];
    String selectedGroup = availableGroups.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة محاضرة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                value: selectedGroup,
                isExpanded: true,
                items: availableGroups
                    .map((g) => DropdownMenuItem(value: g, child: Text(g == 'الجميع' ? 'عام لجميع المجموعات' : 'المجموعة $g')))
                    .toList(),
                onChanged: (v) => setDialogState(() => selectedGroup = v!),
              ),
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: selectedDay,
                isExpanded: true,
                items: _days
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) => setDialogState(() => selectedDay = v!),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('من: '),
                  TextButton(
                     onPressed: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: start,
                      );
                      if (t != null) setDialogState(() => start = t);
                    },
                    child: Text(_formatTimeOfDay(start)),
                  ),
                  const Text(' إلى: '),
                  TextButton(
                    onPressed: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: end,
                      );
                      if (t != null) setDialogState(() => end = t);
                    },
                    child: Text(_formatTimeOfDay(end)),
                  ),
                ],
              ),
              DropdownButton<dynamic>(
                value: buildingId,
                hint: const Text('اختر القاعة/المبنى'),
                isExpanded: true,
                items: _buildings
                    .map(
                      (b) => DropdownMenuItem<dynamic>(
                        value: b['id'],
                        child: Text(b['name']),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setDialogState(() => buildingId = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () {
                if (!_isValidDuration(start, end)) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('المدة يجب أن لا تقل عن ساعتين')),
                  );
                  return;
                }
                if (buildingId != null) {
                  setState(() {
                    _lectures.add({
                      'group': selectedGroup,
                      'day': selectedDay,
                      'start': start,
                      'end': end,
                      'building_id': buildingId,
                    });
                  });
                  Navigator.pop(ctx);
                } else {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('الرجاء اختيار قاعة')),
                  );
                }
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }


  void _addExam() {
    DateTime date = DateTime.now();
    TimeOfDay start = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 11, minute: 0);
    dynamic buildingId;

    final groups = _groupsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final availableGroups = ['الجميع', ...groups];
    String selectedGroup = availableGroups.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة امتحان'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                value: selectedGroup,
                isExpanded: true,
                items: availableGroups
                    .map((g) => DropdownMenuItem(value: g, child: Text(g == 'الجميع' ? 'عام لجميع المجموعات' : 'المجموعة $g')))
                    .toList(),
                onChanged: (v) => setDialogState(() => selectedGroup = v!),
              ),
              ListTile(
                title: Text('التاريخ: ${date.toString().split(' ')[0]}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (d != null) setDialogState(() => date = d);
                },
              ),
              Row(
                children: [
                  const Text('من: '),
                  TextButton(
                    onPressed: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: start,
                      );
                      if (t != null) setDialogState(() => start = t);
                    },
                    child: Text(_formatTimeOfDay(start)),
                  ),
                  const Text(' إلى: '),
                  TextButton(
                    onPressed: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: end,
                      );
                      if (t != null) setDialogState(() => end = t);
                    },
                    child: Text(_formatTimeOfDay(end)),
                  ),
                ],
              ),
              DropdownButton<dynamic>(
                value: buildingId,
                hint: const Text('اختر القاعة/المبنى'),
                isExpanded: true,
                items: _buildings
                    .map(
                      (b) => DropdownMenuItem<dynamic>(
                        value: b['id'],
                        child: Text(b['name']),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setDialogState(() => buildingId = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () {
                if (!_isValidDuration(start, end)) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('مدّة الامتحان يجب أن لا تقل عن ساعتين')),
                  );
                  return;
                }
                if (buildingId != null) {
                  setState(() {
                    _exams.add({
                      'group': selectedGroup,
                      'date': date,
                      'start': start,
                      'end': end,
                      'building_id': buildingId,
                    });
                  });
                  Navigator.pop(ctx);
                } else {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('الرجاء اختيار قاعة')),
                  );
                }
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }
}
