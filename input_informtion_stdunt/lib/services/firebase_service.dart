import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class FirebaseService {
  static final FirebaseFirestore db = FirebaseFirestore.instance;

  // Fetch all colleges
  static Future<List<Map<String, dynamic>>> getColleges() async {
    try {
      final snapshot = await db.collection('colleges').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id; // Include document ID if needed
        return data;
      }).toList();
    } catch (e) {
      return [];
    }
  }

  // Fetch departments for a college
  static Future<List<Map<String, dynamic>>> getDepartments(
    dynamic collegeId, // Can be String or int depending on previous schema, Firestore usually uses String for IDs
  ) async {
    try {
      final snapshot = await db
          .collection('departments')
          .where('college_id', isEqualTo: collegeId)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      return [];
    }
  }

  // Fetch courses for a department including the General Department of its college
  static Future<List<Map<String, dynamic>>> getCoursesForDepartment(String departmentId, String collegeId) async {
    try {
      // 1. Get the general department for this college
      String? generalDeptId;
      final deptsQuery = await db
          .collection('departments')
          .where('college_id', isEqualTo: collegeId)
          .where('name', isEqualTo: 'القسم العام')
          .get();

      if (deptsQuery.docs.isNotEmpty) {
        generalDeptId = deptsQuery.docs.first.id;
      }

      // Fetch ALL courses to allow local filtering for backward compatibility 
      // (old general courses had NO department_id)
      final allCoursesQuery = await db.collection('courses').get();
      
      final filteredDocs = allCoursesQuery.docs.where((doc) {
        final data = doc.data();
        final oldDep = data['department_id']?.toString();
        
        // Old way of General (no department)
        final isOldGeneral = oldDep == null || oldDep.isEmpty;
        // Specific department
        final isTargetDept = oldDep == departmentId;
        // New way of General ('القسم العام' for this college)
        final isNewGeneral = generalDeptId != null && oldDep == generalDeptId;
        
        return isOldGeneral || isTargetDept || isNewGeneral;
      });

      return filteredDocs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      return [];
    }
  }

  // Check if registration is open
  static Future<bool> isRegistrationOpen() async {
    try {
      final doc = await db.collection('system_settings').doc('registration_open').get();
      if (doc.exists) {
        return doc.data()?['value'] == 'true' || doc.data()?['value'] == true;
      }
      return true; // Default to true if not found
    } catch (e) {
      return true;
    }
  }

  // Check if student has registered courses
  static Future<bool> hasStudentRegisteredCourses(String studentId) async {
    try {
      final snapshot = await db
          .collection('student_registrations')
          .where('student_id', isEqualTo: studentId)
          .limit(1)
          .get();
      return snapshot.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Set registration status
  static Future<void> setRegistrationOpen(bool isOpen) async {
    await db.collection('system_settings').doc('registration_open').set({
      'value': isOpen.toString(),
    }, SetOptions(merge: true));
  }

  // Create admin user without logging out current session
  static Future<UserCredential> createSecondaryUser(String email, String password) async {
    FirebaseApp secondaryApp = await Firebase.initializeApp(
      name: 'SecondaryApp',
      options: Firebase.app().options,
    );
    try {
      final auth = FirebaseAuth.instanceFor(app: secondaryApp);
      final cred = await auth.createUserWithEmailAndPassword(
        email: email.trim(), 
        password: password,
      );
      await secondaryApp.delete();
      return cred;
    } catch (e) {
      await secondaryApp.delete();
      rethrow;
    }
  }

  // Get current active semester
  static Future<String?> getCurrentSemester() async {
    try {
      final doc = await db.collection('settings').doc('system').get();
      if (doc.exists) {
        return doc.data()?['current_semester'] as String?;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Start new semester and set students to 'needs_registration' for specific colleges
  static Future<void> startNewSemester(List<String> selectedCollegeIds) async {
    if (selectedCollegeIds.isEmpty) return;

    final batch = db.batch();

    // Auto-generate semester name
    final now = DateTime.now();
    final autoSemesterName = 'فصل - ${now.year}/${now.month}/${now.day}';

    // 1. Update settings/system document
    final systemRef = db.collection('settings').doc('system');
    batch.set(systemRef, {'current_semester': autoSemesterName}, SetOptions(merge: true));

    // 2. Query students and update status only for selected colleges
    final studentsQuery = await db.collection('students').get();
    for (var doc in studentsQuery.docs) {
      final data = doc.data();
      final collegeId = data['college_id']?.toString();
      
      if (collegeId != null && selectedCollegeIds.contains(collegeId)) {
        batch.update(doc.reference, {'status': 'needs_registration'});
      }
    }

    await batch.commit();
  }

  // Master Reset: Wipe all collections
  static Future<void> wipeAllDatabaseData({bool keepSuperAdmin = true}) async {
    final collections = [
      'students',
      'student_registrations',
      'courses',
      'colleges',
      'departments',
      'buildings',
      'security_personnel',
      'settings',
      'system_settings',
      'lecture_schedules',
      'exam_schedules',
      'admins'
    ];

    for (var collectionName in collections) {
      final query = await db.collection(collectionName).get();
      if (query.docs.isEmpty) continue;

      final batch = db.batch();
      for (var doc in query.docs) {
        if (collectionName == 'admins' && keepSuperAdmin) {
          final email = doc.data()['email'];
          if (email == 'mkter378@gmail.com') continue;
        }
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}
