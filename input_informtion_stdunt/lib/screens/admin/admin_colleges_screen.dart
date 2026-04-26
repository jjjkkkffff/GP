import 'package:flutter/material.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_department_courses_screen.dart';
import 'package:input_informtion_stdunt/models/admin_model.dart';

class AdminCollegesScreen extends StatefulWidget {
  final Admin? admin;
  const AdminCollegesScreen({super.key, this.admin});

  @override
  State<AdminCollegesScreen> createState() => _AdminCollegesScreenState();
}

class _AdminCollegesScreenState extends State<AdminCollegesScreen> {
  List<Map<String, dynamic>> _colleges = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchColleges();
  }

  Future<void> _fetchColleges() async {
    try {
      final data = await FirebaseService.getColleges();
      
      List<Map<String, dynamic>> filteredList = data;
      if (widget.admin != null && !widget.admin!.isSuperAdmin && widget.admin!.collegeId != null) {
        filteredList = data.where((c) => c['id'].toString() == widget.admin!.collegeId).toList();
      }

      setState(() {
        _colleges = filteredList;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addCollege() async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة كلية جديدة'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'اسم الكلية'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                try {
                  final docRef = await FirebaseService.db.collection('colleges').add({
                    'name': controller.text,
                  });
                  // التوليد التلقائي للقسم العام
                  await FirebaseService.db.collection('departments').add({
                    'name': 'القسم العام',
                    'college_id': docRef.id,
                  });
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم إضافة الكلية وإنشاء القسم العام بنجاح')),
                    );
                  }
                  _fetchColleges();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('خطأ في الإضافة: $e')),
                    );
                  }
                }
              }
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCollege(dynamic id) async {
    try {
      await FirebaseService.db.collection('colleges').doc(id.toString()).delete();
      _fetchColleges();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم حذف الكلية بنجاح')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e (تأكد من حذف الأقسام أولاً)')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الكليات والأقسام'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      floatingActionButton: (widget.admin?.isSuperAdmin ?? true) 
          ? FloatingActionButton(
              onPressed: _addCollege,
              child: const Icon(Icons.add),
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _colleges.length,
              itemBuilder: (context, index) {
                final college = _colleges[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.account_balance),
                    title: Text(college['name']),
                    subtitle: const Text('اضغط لإدارة الأقسام'),
                    trailing: (widget.admin?.isSuperAdmin ?? true) 
                        ? IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteCollege(college['id']),
                          )
                        : null,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AdminDepartmentsScreen(
                            collegeId: college['id'],
                            collegeName: college['name'],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}

class AdminDepartmentsScreen extends StatefulWidget {
  final dynamic collegeId;
  final String collegeName;
  const AdminDepartmentsScreen({
    super.key,
    required this.collegeId,
    required this.collegeName,
  });

  @override
  State<AdminDepartmentsScreen> createState() => _AdminDepartmentsScreenState();
}

class _AdminDepartmentsScreenState extends State<AdminDepartmentsScreen> {
  List<Map<String, dynamic>> _departments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDepartments();
  }

  Future<void> _fetchDepartments() async {
    try {
      final data = await FirebaseService.getDepartments(widget.collegeId.toString());
      setState(() {
        _departments = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addDepartment() async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة قسم جديد'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'اسم القسم'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                try {
                  await FirebaseService.db.collection('departments').add({
                    'name': controller.text,
                    'college_id': widget.collegeId.toString(),
                  });
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم إضافة القسم بنجاح')),
                    );
                  }
                  _fetchDepartments();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('خطأ في الإضافة: $e')),
                    );
                  }
                }
              }
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteDepartment(dynamic id) async {
    try {
      await FirebaseService.db.collection('departments').doc(id.toString()).delete();
      _fetchDepartments();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم حذف القسم بنجاح')));
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'خطأ في الحذف: $e';

        // Check for foreign key constraint error
        if (e.toString().contains('foreign key constraint') ||
            e.toString().contains('23503')) {
          errorMessage =
              'لا يمكن حذف القسم لأن هناك مواد دراسية مرتبطة به.\n'
              'قم بحذف أو نقل المواد إلى قسم آخر أولاً، أو نفذ السكريبت fix_department_fkey.sql';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('أقسام ${widget.collegeName}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addDepartment,
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _departments.length,
              itemBuilder: (context, index) {
                final dept = _departments[index];
                return Card(
                  child: ListTile(
                    title: Text(dept['name']),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.book, color: Colors.orange),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    AdminDepartmentCoursesScreen(
                                      departmentId: dept['id'],
                                      departmentName: dept['name'],
                                      collegeId: widget.collegeId,
                                      collegeName: widget.collegeName,
                                    ),
                              ),
                            );
                          },
                          tooltip: 'إدارة المواد',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteDepartment(dept['id']),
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
