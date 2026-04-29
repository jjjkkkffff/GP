import 'package:flutter/material.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';
import 'package:input_informtion_stdunt/models/admin_model.dart';

class AdminManagementScreen extends StatefulWidget {
  final Admin? admin;
  const AdminManagementScreen({super.key, this.admin});

  @override
  State<AdminManagementScreen> createState() => _AdminManagementScreenState();
}

class _AdminManagementScreenState extends State<AdminManagementScreen> {
  List<Map<String, dynamic>> _admins = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAdmins();
  }

  Future<void> _fetchAdmins() async {
    setState(() => _isLoading = true);
    try {
      final query = await FirebaseService.db.collection('admins').get();
      final data = query.docs.map((d) {
        final map = d.data();
        map['id'] = d.id;
        return map;
      }).toList();
      setState(() {
        _admins = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطأ في تحميل المشرفين: $e')));
      }
    }
  }

  Future<void> _addAdmin() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    String? selectedCollegeId;

    await showDialog(
      context: context,
      builder: (context) {
        bool isLoadingColleges = true;
        List<Map<String, dynamic>> colleges = [];

        return StatefulBuilder(
          builder: (context, setStateDialog) {
            if (isLoadingColleges) {
              FirebaseService.getColleges().then((data) {
                if (context.mounted) {
                  setStateDialog(() {
                    colleges = data;
                    isLoadingColleges = false;
                  });
                }
              });
            }

            return AlertDialog(
              title: const Text('إضافة مشرف جديد'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'الاسم'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: emailController,
                      decoration: const InputDecoration(
                        labelText: 'البريد الإلكتروني',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: passwordController,
                      decoration: const InputDecoration(labelText: 'كلمة المرور'),
                      obscureText: true,
                    ),
                    const SizedBox(height: 16),
                    if (isLoadingColleges)
                      const CircularProgressIndicator()
                    else
                      DropdownButtonFormField<String?>(
                        decoration: const InputDecoration(labelText: 'الكلية (اختياري)'),
                        initialValue: selectedCollegeId,
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('بدون تحديد (مشرف أساسي)'),
                          ),
                          ...colleges.map(
                            (c) => DropdownMenuItem<String?>(
                              value: c['id'].toString(),
                              child: Text(c['name']),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          setStateDialog(() {
                            selectedCollegeId = val;
                          });
                        },
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إلغاء'),
                ),
                TextButton(
                  onPressed: () async {
                    if (nameController.text.isNotEmpty &&
                        emailController.text.isNotEmpty &&
                        passwordController.text.isNotEmpty) {
                      try {
                        // Show loading indicator
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) => const Center(child: CircularProgressIndicator()),
                        );

                        final cred = await FirebaseService.createSecondaryUser(
                          emailController.text, 
                          passwordController.text
                        );

                        // Create a virtual account for the scanner app as well and save under its UID
                        String? virtualUid;
                        try {
                          final virtualCred = await FirebaseService.createSecondaryUser(
                            '${emailController.text.trim()}@security.app', 
                            passwordController.text
                          );
                          virtualUid = virtualCred.user!.uid;
                        } catch (_) {
                          // If it already exists, unfortunately we can't easily get the UID without a cloud function
                          // But we'll try to save it under the main UID regardless
                        }

                        await FirebaseService.db.collection('admins').doc(cred.user!.uid).set({
                          'name': nameController.text,
                          'email': emailController.text,
                          'role': selectedCollegeId == null ? 'super_admin' : 'admin',
                          if (selectedCollegeId != null) 'college_id': selectedCollegeId,
                          'password': passwordController.text,
                        });
                        
                        // Add to security_personnel to allow scanner app login (Main UID)
                        await FirebaseService.db.collection('security_personnel').doc(cred.user!.uid).set({
                          'name': nameController.text,
                          'username': emailController.text,
                          'email': emailController.text,
                          'role': selectedCollegeId == null ? 'super_admin' : 'admin',
                          'is_admin': true,
                          'password': passwordController.text,
                          'created_at': DateTime.now().toIso8601String(),
                        });

                        // Add to security_personnel under the Virtual UID
                        if (virtualUid != null) {
                          await FirebaseService.db.collection('security_personnel').doc(virtualUid).set({
                            'name': nameController.text,
                            'username': emailController.text,
                            'email': '${emailController.text.trim()}@security.app',
                            'role': selectedCollegeId == null ? 'super_admin' : 'admin',
                            'is_admin': true,
                            'password': passwordController.text,
                            'created_at': DateTime.now().toIso8601String(),
                          });
                        }
                        if (context.mounted) {
                          Navigator.pop(context); // Close loading indicator
                          Navigator.pop(context); // Close add dialog
                          _fetchAdmins();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم إضافة المشرف بنجاح')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          Navigator.pop(context); // Close loading indicator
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
            );
          },
        );
      },
    );
  }
  Future<void> _deleteAdmin(String id, String email) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف المشرف: $email؟'),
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
        await FirebaseService.db.collection('admins').doc(id).delete();
        await FirebaseService.db.collection('security_personnel').doc(id).delete();
        _fetchAdmins();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('تم حذف المشرف بنجاح')));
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
        title: const Text('إدارة المشرفين'),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      floatingActionButton: widget.admin?.isSuperAdmin == true
          ? FloatingActionButton(
              onPressed: _addAdmin,
              child: const Icon(Icons.add),
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _admins.isEmpty
          ? const Center(child: Text('لا يوجد مشرفين'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _admins.length,
              itemBuilder: (context, index) {
                final admin = _admins[index];
                final isSuperAdmin = admin['role'] == 'super_admin';
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isSuperAdmin
                          ? Colors.red
                          : Colors.blueGrey,
                      child: Icon(
                        isSuperAdmin ? Icons.verified_user : Icons.person,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(admin['name'] ?? admin['email']),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(admin['email']),
                        if (widget.admin?.isSuperAdmin == true && admin['password'] != null)
                          Text(
                            'كلمة المرور: ${admin['password']}', 
                            style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold),
                          ),
                        if (isSuperAdmin)
                          const Text(
                            'مشرف رئيسي',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                    trailing: (widget.admin?.isSuperAdmin == true && !isSuperAdmin)
                        ? IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteAdmin(
                              admin['id'].toString(),
                              admin['email'],
                            ),
                          )
                        : isSuperAdmin
                            ? const Icon(Icons.lock, color: Colors.grey)
                            : const SizedBox(),
                  ),
                );
              },
            ),
    );
  }
}
