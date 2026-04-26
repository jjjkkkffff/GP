import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:input_informtion_stdunt/models/student_model.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';
import 'package:input_informtion_stdunt/models/admin_model.dart';

class AdminStudentListScreen extends StatefulWidget {
  final Admin? admin;
  const AdminStudentListScreen({super.key, this.admin});

  @override
  State<AdminStudentListScreen> createState() => _AdminStudentListScreenState();
}

class _AdminStudentListScreenState extends State<AdminStudentListScreen> {
  List<Student> _students = [];
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchStudents();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ... fetchStudents and deleteStudent remain same ...

  Future<void> _fetchStudents() async {
    try {
      final query = await FirebaseService.db.collection('students').get();
      final data = query.docs.map((d) {
        final map = d.data();
        map['id'] = d.id;
        return map;
      }).toList();
      
      var parsedStudents = data.map((json) => Student.fromJson(json)).toList();
      
      if (widget.admin != null && !widget.admin!.isSuperAdmin && widget.admin!.collegeId != null) {
        parsedStudents = parsedStudents.where((s) => s.collegeId.toString() == widget.admin!.collegeId).toList();
      }

      setState(() {
        _students = parsedStudents;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteStudent(String id) async {
    try {
      await FirebaseService.db.collection('students').doc(id).delete();
      setState(() {
        _students.removeWhere((s) => s.id == id);
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم حذف الطالب بنجاح')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة الطلاب'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
          ),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'تسجيل جديد'),
              Tab(text: 'تسجيل دخول'),
              Tab(text: 'المقبولين'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: 'بحث برقم القيد أو الاسم',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      children: [
                        _buildStudentList(_newPendingStudents),
                        _buildStudentList(_returningPendingStudents),
                        _buildStudentList(_approvedStudents),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentList(List<Student> list) {
    if (list.isEmpty) {
      return const Center(child: Text('لا يوجد طلاب'));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final student = list[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundImage: student.photoUrl != null
                  ? NetworkImage(student.photoUrl!)
                  : null,
              child: student.photoUrl == null
                  ? const Icon(Icons.person)
                  : null,
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    student.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge(student.status),
              ],
            ),
            subtitle: Text(student.studentId),
            onTap: () => _showStudentDetails(student),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (student.status == 'pending')
                  IconButton(
                    icon: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    tooltip: 'اعتماد',
                    onPressed: () =>
                        _updateStatus(student.id!, 'approved'),
                  ),
                IconButton(
                  icon: const Icon(
                    Icons.delete,
                    color: Colors.red,
                  ),
                  tooltip: 'حذف',
                  onPressed: () => _confirmDelete(student),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Student> get _searchedStudents {
    if (_searchQuery.isEmpty) return _students;
    return _students.where((s) {
      return s.studentId.contains(_searchQuery) ||
          s.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  List<Student> get _pendingStudents => _searchedStudents.where((s) => s.status == 'pending').toList();
  List<Student> get _newPendingStudents => _pendingStudents.where((s) => s.approvedSemester == null).toList();
  List<Student> get _returningPendingStudents => _pendingStudents.where((s) => s.approvedSemester != null).toList();
  List<Student> get _approvedStudents => _searchedStudents.where((s) => s.status == 'approved').toList();

  Widget _buildStatusBadge(String status) {
    Color color = Colors.grey;
    String text = 'غير معروف';
    if (status == 'pending') {
      color = Colors.orange;
      text = 'معلق';
    } else if (status == 'approved') {
      color = Colors.green;
      text = 'معتمد';
    } else if (status == 'rejected') {
      color = Colors.red;
      text = 'مرفوض';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 10),
      ),
    );
  }

  Future<void> _updateStatus(String id, String newStatus) async {
    try {
      String? currentSemester;
      if (newStatus == 'approved') {
        currentSemester = await FirebaseService.getCurrentSemester();
      }

      final updateData = <String, dynamic>{'status': newStatus};
      if (currentSemester != null) {
        updateData['approved_semester'] = currentSemester;
      }

      await FirebaseService.db
          .collection('students')
          .doc(id)
          .update(updateData);
      setState(() {
        final index = _students.indexWhere((s) => s.id == id);
        if (index != -1) {
          // Create a new copy with updated status since fields are final
          // In real app better to use copyWith
          _students[index] = Student(
            id: _students[index].id,
            name: _students[index].name,
            studentId: _students[index].studentId,
            collegeId: _students[index].collegeId,
            departmentId: _students[index].departmentId,
            photoUrl: _students[index].photoUrl,
            status: newStatus,
            approvedSemester: currentSemester ?? _students[index].approvedSemester,
            collegeName: _students[index].collegeName,
            departmentName: _students[index].departmentName,
          );
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم تحديث الحالة بنجاح')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showStudentDetails(Student student) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(student.name),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Photo
                if (student.photoUrl != null)
                  Container(
                    height: 120,
                    width: 120,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      image: DecorationImage(
                        image: NetworkImage(student.photoUrl!),
                        fit: BoxFit.cover,
                      ),
                      border: Border.all(color: Colors.blue, width: 2),
                    ),
                  )
                else
                  const CircleAvatar(
                    radius: 50,
                    child: Icon(Icons.person, size: 50),
                  ),

                const SizedBox(height: 16),

                // 2. Details
                _buildDetailRow('رقم القيد الجامعي:', student.studentId),
                _buildDetailRow(
                  'الحالة:',
                  student.status == 'approved' ? 'معتمد' : 'معلق',
                ),
                if (student.studentType != null)
                  _buildDetailRow('نوع القيد:', student.studentType!),
                if (student.academicEmail != null)
                  _buildDetailRow('البريد الأكاديمي:', student.academicEmail!),

                // 3. Async Fetch College/Dept Names
                FutureBuilder<Map<String, String>>(
                  future: _fetchCollegeAndDeptName(
                    student.collegeId,
                    student.departmentId,
                  ),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox.shrink();
                    return Column(
                      children: [
                        _buildDetailRow(
                          'الكلية:',
                          snapshot.data?['college'] ?? '-',
                        ),
                        _buildDetailRow(
                          'القسم:',
                          snapshot.data?['dept'] ?? '-',
                        ),
                      ],
                    );
                  },
                ),

                const Divider(height: 32),

                // 4. Courses
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'المواد المسجلة:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                const SizedBox(height: 8),
                FutureBuilder<List<String>>(
                  future: _fetchStudentCoursesNames(student.id!),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Text(
                        'خطأ: ${snapshot.error}',
                        style: const TextStyle(color: Colors.red),
                      );
                    }
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Align(
                        alignment: Alignment.centerRight,
                        child: Text('لا توجد مواد مسجلة'),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: snapshot.data!
                          .map(
                            (name) => Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(8),
                              margin: const EdgeInsets.only(bottom: 4),
                              color: Colors.grey[100],
                              child: Text(name),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                if (student.status == 'pending') ...[
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context); // Close dialog
                      context.push('/admin/student_edit_courses', extra: student);
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('تعديل المواد'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, String>> _fetchCollegeAndDeptName(
    String cId,
    String dId,
  ) async {
    try {
      final cRes = await FirebaseService.db
          .collection('colleges')
          .doc(cId.toString())
          .get();
      final dRes = await FirebaseService.db
          .collection('departments')
          .doc(dId.toString())
          .get();
      return {
        'college': cRes.data()?['name'] ?? 'Unknown',
        'dept': dRes.data()?['name'] ?? 'Unknown',
      };
    } catch (e) {
      return {'college': 'غير معروف', 'dept': 'غير معروف'};
    }
  }

  Future<List<String>> _fetchStudentCoursesNames(String studentId) async {
    try {
      final regQuery = await FirebaseService.db
          .collection('student_registrations')
          .where('student_id', isEqualTo: studentId)
          .get();

      final registrations = regQuery.docs.map((r) => r.data()).toList();

      if (registrations.isEmpty) return [];

      final List<String> result = [];
      for (var reg in registrations) {
        final cId = reg['course_id'];
        final gName = reg['selected_group'] ?? 'غير محدد';
        
        final cDoc = await FirebaseService.db.collection('courses').doc(cId.toString()).get();
        final cName = cDoc.data()?['name'] ?? 'مادة غير معروفة';
        
        result.add('$cName - (المجموعة: $gName)');
      }

      return result;
    } catch (e) {
      return ['تعذر تحميل المواد'];
    }
  }

  void _confirmDelete(Student student) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الطالب'),
        content: const Text('هل أنت متأكد من حذف هذا الطالب؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteStudent(student.id!);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
