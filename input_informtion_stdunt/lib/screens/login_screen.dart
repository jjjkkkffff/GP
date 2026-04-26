import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:input_informtion_stdunt/models/student_model.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _idController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _login() async {
    if (_idController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('الرجاء تعبئة جميع الحقول')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final pseudoEmail = '${_idController.text.trim()}@student.local';
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: pseudoEmail,
          password: _passwordController.text,
        );

        // 1. Authenticate / Find Student
        final query = await FirebaseService.db
            .collection('students')
            .doc(cred.user!.uid)
            .get();
        
        if (!query.exists) {
          await FirebaseAuth.instance.signOut();
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('هذا الحساب ليس حساب طالب')));
          }
          setState(() => _isLoading = false);
          return;
        }

        final response = query.data()!;
        response['id'] = query.id;
        final student = Student.fromJson(response);

      // 2. Check registration rules
      final currentSemester = await FirebaseService.getCurrentSemester();
      
      bool needsToRegister = false;
      if (student.status == 'needs_registration') {
        needsToRegister = true;
      } else if (currentSemester != null && student.approvedSemester != currentSemester) {
        needsToRegister = true;
      }

      if (needsToRegister || student.status == 'rejected') {
        final isOpen = await FirebaseService.isRegistrationOpen();
        if (!isOpen) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('عذراً، التسجيل مغلق حالياً'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          setState(() => _isLoading = false);
          return;
        }
        if (mounted) context.go('/course_selection', extra: student);
        return;
      }

      // 3. Otherwise, check current status
      if (student.status == 'pending') {
        if (mounted) context.go('/waiting_approval', extra: student);
      } else if (student.status == 'approved') {
        if (mounted) context.go('/qr', extra: student);
      } else {
        // Fallback for new students with no specific status yet
        final hasRegistered = await FirebaseService.hasStudentRegisteredCourses(student.id!);
        if (hasRegistered) {
          if (mounted) context.go('/waiting_approval', extra: student);
        } else {
          final isOpen = await FirebaseService.isRegistrationOpen();
          if (!isOpen) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('عذراً، التسجيل مغلق حالياً'), backgroundColor: Colors.orange),
              );
            }
            setState(() => _isLoading = false);
            return;
          }
          if (mounted) context.go('/course_selection', extra: student);
        }
      }
    } on FirebaseAuthException {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('بيانات التسجيل غير صحيحة')));
      }
      setState(() => _isLoading = false);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل الدخول')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock_person, size: 80, color: Color(0xFF1E88E5)),
              const SizedBox(height: 32),

              TextField(
                controller: _idController,
                decoration: const InputDecoration(
                  labelText: 'رقم القيد الجامعي',
                  prefixIcon: Icon(Icons.badge),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور',
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _isLoading ? null : _login,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFF1E88E5),
                  foregroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'تسجيل الدخول',
                        style: TextStyle(fontSize: 18),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
