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
      // Fetch all departments for this college to filter shared courses
      final deptsQuery = await db.collection('departments').where('college_id', isEqualTo: collegeId).get();
      final collegeDeptIds = deptsQuery.docs.map((d) => d.id).toSet();

      // Find the "General Department" ID for backward compatibility
      String? generalDeptId;
      try {
        final gDept = deptsQuery.docs.firstWhere((d) => d.data()['name'] == 'القسم العام');
        generalDeptId = gDept.id;
      } catch (_) {}

      final allCoursesQuery = await db.collection('courses').get();
      
      final filteredDocs = allCoursesQuery.docs.where((doc) {
        final data = doc.data();
        
        List<String> deps = [];
        if (data['department_ids'] != null) {
          deps = List<String>.from(data['department_ids'].map((x) => x.toString()));
        } else if (data['department_id'] != null && data['department_id'].toString().isNotEmpty) {
          deps = [data['department_id'].toString()];
        }

        // Is it the old system's university-wide general course?
        final isOldGeneral = deps.isEmpty;
        
        if (departmentId == 'shared_courses') {
          // A shared course is assigned to multiple departments, and at least one is in this college
          return deps.length > 1 && deps.any((id) => collegeDeptIds.contains(id));
        }

        // New system: The course explicitly includes this department
        final isTargetDept = deps.contains(departmentId);
        
        // Backward compatibility: If we're querying a specific department, 
        // also include old general courses, and courses assigned to "القسم العام"
        final isNewGeneral = generalDeptId != null && deps.contains(generalDeptId);
        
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
