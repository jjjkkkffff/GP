import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:input_informtion_stdunt/screens/course_selection_screen.dart';
import 'package:input_informtion_stdunt/screens/login_screen.dart';
import 'package:input_informtion_stdunt/screens/qr_screen.dart';
import 'package:input_informtion_stdunt/screens/welcome_screen.dart';
import 'package:input_informtion_stdunt/screens/register_screen.dart';
import 'package:input_informtion_stdunt/screens/waiting_approval_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:input_informtion_stdunt/firebase_options.dart';
import 'package:input_informtion_stdunt/models/student_model.dart';
import 'package:input_informtion_stdunt/models/admin_model.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_login_screen.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_dashboard_screen.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_student_list_screen.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_course_management_screen.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_buildings_screen.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_colleges_screen.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_management_screen.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_student_course_edit_screen.dart';
import 'package:input_informtion_stdunt/screens/admin/admin_security_management_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // حساب المشرف الأساسي للمشروع
  try {
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: 'mkter378@gmail.com',
      password: '0912867033',
    );
    await FirebaseFirestore.instance.collection('admins').doc(cred.user!.uid).set({
      'email': 'mkter378@gmail.com',
      'name': 'المدير العام',
      'role': 'super_admin',
    });
    debugPrint('*** تم إنشاء حساب المشرف بنجاح ***');
  } catch (e) {
    debugPrint('*** إنشاء حساب المشرف: $e ***');
  }
  runApp(const MyApp());
}

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const WelcomeScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/course_selection',
      builder: (context, state) {
        Student? student;
        if (state.extra is Student) {
          student = state.extra as Student;
        } else if (state.extra is Map) {
          student = Student.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return CourseSelectionScreen(student: student);
      },
    ),
    GoRoute(
      path: '/qr',
      builder: (context, state) {
        Student? student;
        if (state.extra is Student) {
          student = state.extra as Student;
        } else if (state.extra is Map) {
          student = Student.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return QrScreen(student: student);
      },
    ),
    GoRoute(
      path: '/waiting_approval',
      builder: (context, state) {
        Student? student;
        if (state.extra is Student) {
          student = state.extra as Student;
        } else if (state.extra is Map) {
          student = Student.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return WaitingApprovalScreen(student: student!);
      },
    ),
    // Admin Routes
    GoRoute(
      path: '/admin/login',
      builder: (context, state) => const AdminLoginScreen(),
    ),
    GoRoute(
      path: '/admin/dashboard',
      builder: (context, state) {
        Admin? admin;
        if (state.extra is Admin) {
          admin = state.extra as Admin;
        } else if (state.extra is Map) {
          admin = Admin.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return AdminDashboardScreen(admin: admin);
      },
    ),
    GoRoute(
      path: '/admin/students',
      builder: (context, state) {
        Admin? admin;
        if (state.extra is Admin) {
          admin = state.extra as Admin;
        } else if (state.extra is Map) {
          admin = Admin.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return AdminStudentListScreen(admin: admin);
      },
    ),
    GoRoute(
      path: '/admin/courses',
      builder: (context, state) => const AdminCourseManagementScreen(),
    ),
    GoRoute(
      path: '/admin/colleges',
      builder: (context, state) {
        Admin? admin;
        if (state.extra is Admin) {
          admin = state.extra as Admin;
        } else if (state.extra is Map) {
          admin = Admin.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return AdminCollegesScreen(admin: admin);
      },
    ),
    GoRoute(
      path: '/admin/buildings',
      builder: (context, state) {
        Admin? admin;
        if (state.extra is Admin) {
          admin = state.extra as Admin;
        } else if (state.extra is Map) {
          admin = Admin.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return AdminBuildingsScreen(admin: admin);
      },
    ),
    GoRoute(
      path: '/admin/management',
      builder: (context, state) {
        Admin? admin;
        if (state.extra is Admin) {
          admin = state.extra as Admin;
        } else if (state.extra is Map) {
          admin = Admin.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return AdminManagementScreen(admin: admin);
      },
    ),
    GoRoute(
      path: '/admin/student_edit_courses',
      builder: (context, state) {
        Student? student;
        if (state.extra is Student) {
          student = state.extra as Student;
        } else if (state.extra is Map) {
          student = Student.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return AdminStudentCourseEditScreen(student: student!);
      },
    ),
    GoRoute(
      path: '/admin/security',
      builder: (context, state) {
        Admin? admin;
        if (state.extra is Admin) {
          admin = state.extra as Admin;
        } else if (state.extra is Map) {
          admin = Admin.fromJson(Map<String, dynamic>.from(state.extra as Map));
        }
        return AdminSecurityManagementScreen(admin: admin);
      },
    ),
  ],
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'البطاقة الذكية - جامعة سرت',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      locale: const Locale('ar'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar')],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5), // Blue
          surface: Colors.white,
        ),
        useMaterial3: true,
        textTheme: GoogleFonts.cairoTextTheme(Theme.of(context).textTheme),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }
}
