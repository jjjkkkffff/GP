import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:input_informtion_stdunt/models/admin_model.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  final Admin? admin;
  const AdminDashboardScreen({super.key, this.admin});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم المشرفين'),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => context.go('/'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (widget.admin?.isSuperAdmin ?? true) ...[
            _AdminCard(
              title: 'بدء فصل دراسي جديد',
              icon: Icons.date_range,
              color: Colors.green,
              onTap: () => _confirmStartNewSemester(),
              description: 'بدء فصل جديد وإجبار جميع الطلاب على التسجيل',
            ),
            const Divider(height: 32),
          ],
          _AdminCard(
            title: 'إدارة الطلاب',
            icon: Icons.people,
            color: Colors.blue,
            onTap: () => context.push('/admin/students', extra: widget.admin),
            description: 'عرض، ومراجعة الطلاب المسجلين',
          ),
          const SizedBox(height: 16),
          _AdminCard(
            title: 'إدارة الكليات والأقسام',
            icon: Icons.account_balance,
            color: Colors.purple,
            onTap: () => context.push('/admin/colleges', extra: widget.admin),
            description: 'إدارة الكليات والأقسام والمواد',
          ),
          if (widget.admin?.isSuperAdmin ?? true) ...[
            const SizedBox(height: 16),
            _AdminCard(
              title: 'إدارة المباني والقاعات',
              icon: Icons.location_city,
              color: Colors.brown,
              onTap: () => context.push('/admin/buildings', extra: widget.admin),
              description: 'إضافة وحذف المباني والقاعات الدراسية',
            ),
            const SizedBox(height: 16),
            _AdminCard(
              title: 'إدارة المشرفين',
              icon: Icons.admin_panel_settings,
              color: Colors.red,
              onTap: () => context.push('/admin/management', extra: widget.admin),
              description: 'إضافة وحذف المشرفين',
            ),
            const SizedBox(height: 16),
            _AdminCard(
              title: 'إدارة رجال الأمن',
              icon: Icons.security,
              color: Colors.orange,
              onTap: () => context.push('/admin/security', extra: widget.admin),
              description: 'إدارة حسابات رجال الأمن لتطبيق القارئ',
            ),
            const SizedBox(height: 16),
            _AdminCard(
              title: 'تصفير النظام بالكامل',
              icon: Icons.dangerous,
              color: Colors.red,
              onTap: () => _confirmMasterReset(),
              description: 'حذف جميع البيانات (طلاب، مواد، أقسام، كليات) وإرجاع النظام لحالة المصنع',
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmMasterReset() async {
    final controller = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 8),
            Text('تحذير: تصفير كامل للنظام'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'أنت على وشك حذف "جميع" البيانات في قاعدة البيانات، بما في ذلك:\n'
              '• الطلاب وسجلاتهم\n'
              '• الكليات والأقسام والمواد\n'
              '• جداول المحاضرات والامتحانات\n'
              '• حسابات رجال الأمن والمشرفين (باستثناء حسابك الشخصي)\n\n'
              'هذا الإجراء غير قابل للتراجع. لتأكيد الحذف، اكتب الكلمة التالية بالإنجليزية:',
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'RESET',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                  letterSpacing: 4,
                  color: Colors.red,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                hintText: 'اكتب RESET هنا',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().toUpperCase() == 'RESET') {
                Navigator.pop(context, true);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('تأكيد الحذف النهائي'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );
        try {
          await FirebaseService.wipeAllDatabaseData(keepSuperAdmin: true);
          if (mounted) {
            Navigator.pop(context); // close loader
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم تصفير النظام بالكامل بنجاح')),
            );
            // Optionally redirect or refresh
            context.go('/admin/dashboard', extra: widget.admin);
          }
        } catch (e) {
          if (mounted) {
            Navigator.pop(context); // close loader
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('خطأ أثناء المسح: $e')),
            );
          }
        }
      }
    }
  }

  Future<void> _confirmStartNewSemester() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    
    List<Map<String, dynamic>> colleges = [];
    try {
      colleges = await FirebaseService.getColleges();
    } catch (e) {
      // ignore
    }
    
    if (mounted) Navigator.pop(context);

    if (colleges.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لا توجد كليات مسجلة في النظام لبدء الفصل.')),
        );
      }
      return;
    }

    final List<String> selectedCollegeIds = [];

    if (!mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateBuilder) {
          return AlertDialog(
            title: const Text('بدء فصل دراسي جديد'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'اختر الكليات التي سيبدأ فيها الفصل الدراسي الجديد. '
                    'سيُطلب من طلاب هذه الكليات تسجيل المواد من جديد، ولن تتأثر الكليات الأخرى.',
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: colleges.length,
                      itemBuilder: (context, index) {
                        final college = colleges[index];
                        final cId = college['id'].toString();
                        final cName = college['name'] ?? 'بدون اسم';
                        
                        return CheckboxListTile(
                          title: Text(cName),
                          value: selectedCollegeIds.contains(cId),
                          onChanged: (val) {
                            setStateBuilder(() {
                              if (val == true) {
                                selectedCollegeIds.add(cId);
                              } else {
                                selectedCollegeIds.remove(cId);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: selectedCollegeIds.isEmpty ? null : () {
                  Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text('إطلاق الفصل للمختارين'),
              ),
            ],
          );
        }
      ),
    );

    if (confirm == true && selectedCollegeIds.isNotEmpty) {
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );
        try {
          await FirebaseService.startNewSemester(selectedCollegeIds);
          if (mounted) {
            Navigator.pop(context); // close loader
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم بدء الفصل الدراسي بنجاح للكليات المحددة.')),
            );
          }
        } catch (e) {
          if (mounted) {
            Navigator.pop(context); // close loader
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('خطأ: $e')),
            );
          }
        }
      }
    }
  }
}

class _AdminCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String description;

  const _AdminCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
