import 'package:flutter/material.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';
import 'package:input_informtion_stdunt/models/admin_model.dart';

class AdminSecurityManagementScreen extends StatefulWidget {
  final Admin? admin;
  const AdminSecurityManagementScreen({super.key, this.admin});

  @override
  State<AdminSecurityManagementScreen> createState() => _AdminSecurityManagementScreenState();
}

class _AdminSecurityManagementScreenState extends State<AdminSecurityManagementScreen> {
  List<Map<String, dynamic>> _securityPersonnel = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSecurityPersonnel();
  }

  Future<void> _fetchSecurityPersonnel() async {
    setState(() => _isLoading = true);
    try {
      final query = await FirebaseService.db.collection('security_personnel').get();
      final data = query.docs
          .map((d) {
            final map = d.data();
            map['id'] = d.id;
            return map;
          })
          .where((map) => map['is_admin'] != true)
          .toList();
      setState(() {
        _securityPersonnel = data;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحميل بيانات رجال الأمن: $e')),
        );
      }
    }
  }

  Future<void> _addSecurityPerson() async {
    final nameController = TextEditingController();
    final usernameController = TextEditingController();
    final passwordController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('إضافة رجل أمن جديد'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'الاسم الكامل',
                    hintText: 'مثال: محمد علي',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: usernameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم المستخدم',
                    hintText: 'سيستخدم لتسجيل الدخول في تطبيق القارئ',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  decoration: const InputDecoration(labelText: 'كلمة المرور'),
                  obscureText: true,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty ||
                    usernameController.text.trim().isEmpty ||
                    passwordController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('يرجى ملء جميع الحقول')),
                  );
                  return;
                }

                // Append virtual domain for Firebase Auth
                final virtualEmail = '${usernameController.text.trim()}@security.app';

                try {
                  // Show loading indicator
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const Center(child: CircularProgressIndicator()),
                  );

                  // Create user in Firebase Auth
                  final cred = await FirebaseService.createSecondaryUser(
                    virtualEmail,
                    passwordController.text,
                  );

                  // Save to Firestore
                  await FirebaseService.db.collection('security_personnel').doc(cred.user!.uid).set({
                    'name': nameController.text.trim(),
                    'username': usernameController.text.trim(),
                    'email': virtualEmail,
                    'created_at': DateTime.now().toIso8601String(),
                    'password': passwordController.text,
                  });

                  if (context.mounted) {
                    Navigator.pop(context); // Close loading indicator
                    Navigator.pop(context); // Close add dialog
                    _fetchSecurityPersonnel();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم إضافة رجل الأمن بنجاح')),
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
              },
              child: const Text('إضافة'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteSecurityPerson(String id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف حساب: $name؟'),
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
        await FirebaseService.db.collection('security_personnel').doc(id).delete();
        _fetchSecurityPersonnel();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم حذف الحساب بنجاح')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ في الحذف: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة رجال الأمن'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addSecurityPerson,
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _securityPersonnel.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.security, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('لا يوجد رجال أمن مسجلين حالياً'),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _securityPersonnel.length,
                  itemBuilder: (context, index) {
                    final person = _securityPersonnel[index];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Colors.orange,
                          child: Icon(Icons.person, color: Colors.white),
                        ),
                        title: Text(person['name'] ?? 'بدون اسم'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('اسم المستخدم: ${person['username']}'),
                            if (widget.admin?.isSuperAdmin == true && person['password'] != null)
                              Text(
                                'كلمة المرور: ${person['password']}', 
                                style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold),
                              ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteSecurityPerson(
                            person['id'].toString(),
                            person['name'] ?? person['username'],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
