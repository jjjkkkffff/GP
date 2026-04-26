import 'dart:io';
import 'package:flutter/foundation.dart'; // For kIsWeb
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:input_informtion_stdunt/models/student_model.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _studentIdController = TextEditingController();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _academicEmailController = TextEditingController();

  // State variables
  List<Map<String, dynamic>> _colleges = [];
  List<Map<String, dynamic>> _departments = [];
  String? _selectedCollegeId;
  String? _selectedDepartmentId;
  String? _selectedStudentType;
  bool _isLoading = false;

  // Image
  XFile? _imageFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadColleges();
  }

  Future<void> _loadColleges() async {
    final colleges = await FirebaseService.getColleges();
    setState(() {
      _colleges = colleges;
    });
  }

  Future<void> _loadDepartments(String collegeId) async {
    // Firebase uses strings for IDs
    final departments = await FirebaseService.getDepartments(collegeId);
    setState(() {
      _departments = departments;
      _selectedDepartmentId = null;
    });
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _imageFile = image;
      });
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        if (_passwordController.text != _confirmPasswordController.text) {
          throw Exception('كلمتا المرور غير متطابقتين');
        }

        final pseudoEmail = '${_studentIdController.text.trim()}@student.local';
        
        // Ensure image is picked
        if (_imageFile == null) {
          throw Exception('يجب رفع صورة شخصية لإتمام عملية التسجيل');
        }

        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: pseudoEmail,
          password: _passwordController.text,
        );

        final student = Student(
          id: cred.user!.uid,
          name: _nameController.text,
          studentId: _studentIdController.text,
          collegeId: _selectedCollegeId!,
          departmentId: _selectedDepartmentId!,
          photoUrl: _imageFile?.path,
          academicEmail: _academicEmailController.text.trim(),
          studentType: _selectedStudentType!,
        );

        // Insert into Firestore
        final docRef = FirebaseService.db.collection('students').doc(cred.user!.uid);
        final studentJson = student.toJson();
        studentJson['id'] = docRef.id;
        await docRef.set(studentJson);

        final createdStudent = Student.fromJson(studentJson);

        final displayStudent = Student(
          id: createdStudent.id,
          name: createdStudent.name,
          studentId: createdStudent.studentId,
          collegeId: createdStudent.collegeId,
          departmentId: createdStudent.departmentId,
          photoUrl: createdStudent.photoUrl,
          academicEmail: createdStudent.academicEmail,
          studentType: createdStudent.studentType,
          collegeName: _colleges.firstWhere(
            (c) => c['id'].toString() == _selectedCollegeId,
          )['name'],
          departmentName: _departments.firstWhere(
            (d) => d['id'].toString() == _selectedDepartmentId,
          )['name'],
        );

        if (mounted) {
          context.go('/course_selection', extra: displayStudent);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('حدث خطأ أثناء التسجيل: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل طالب جديد')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image Upload
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: CircleAvatar(
                    radius: 60,
                    backgroundColor: _imageFile == null
                        ? Colors.red[100]
                        : Colors.grey[200], // Red tint if missing
                    backgroundImage: _imageFile != null
                        ? (kIsWeb
                                  ? NetworkImage(_imageFile!.path)
                                  : FileImage(File(_imageFile!.path)))
                              as ImageProvider
                        : null,
                    child: _imageFile == null
                        ? const Icon(
                            Icons.add_a_photo,
                            size: 40,
                            color: Colors.red, // Red icon
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_imageFile == null)
                const Center(
                  child: Text(
                    'مطلوب: يجب رفع صورة شخصية واضحة',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              // Warning Message
              Card(
                color: Colors.amber.shade50,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.amber.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.amber.shade900),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'تنبيه هام: يرجى التأكد من أن جميع البيانات المدخلة صحيحة ومطابقة للواقع. يتحمل الطالب كافة التبعات القانونية في حال الاستهتار أو إدخال بيانات مضللة.',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.brown,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Fields
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'اسم الطالب بالكامل',
                ),
                validator: (value) =>
                    value!.isEmpty ? 'يرجى إدخال الاسم' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _studentIdController,
                decoration: const InputDecoration(
                  labelText: 'رقم القيد الجامعي',
                ),
                validator: (value) =>
                    value!.isEmpty ? 'يرجى إدخال رقم القيد الجامعي' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور',
                ),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'يرجى إدخال كلمة المرور';
                  }
                  if (value.length < 6) {
                    return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmPasswordController,
                decoration: const InputDecoration(
                  labelText: 'تأكيد كلمة المرور',
                ),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'يرجى تأكيد كلمة المرور';
                  }
                  if (value != _passwordController.text) {
                    return 'كلمتا المرور غير متطابقتين';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _academicEmailController,
                decoration: const InputDecoration(
                  labelText: 'البريد الأكاديمي',
                  hintText: 'example@su.edu.ly',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'يرجى إدخال البريد الأكاديمي';
                  }
                  if (!value.trim().endsWith('@su.edu.ly')) {
                    return 'البريد الأكاديمي يجب أن ينتهي بـ @su.edu.ly';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'نوع القيد'),
                initialValue: _selectedStudentType,
                items: const [
                  DropdownMenuItem(value: 'نظامي', child: Text('نظامي')),
                  DropdownMenuItem(value: 'انتساب', child: Text('انتساب')),
                ],
                onChanged: (value) {
                  setState(() => _selectedStudentType = value);
                },
                validator: (value) => value == null ? 'يرجى اختيار نوع القيد' : null,
              ),
              const SizedBox(height: 16),

              // Dropdowns
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'الكلية'),
                initialValue: _selectedCollegeId,
                items: _colleges.map((college) {
                  return DropdownMenuItem<String>(
                    value: college['id'].toString(),
                    child: Text(college['name'] ?? 'Unknown'),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCollegeId = value;
                  });
                  if (value != null) _loadDepartments(value);
                },
                validator: (value) =>
                    value == null ? 'يرجى اختيار الكلية' : null,
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'القسم'),
                initialValue: _selectedDepartmentId,
                items: _departments.map((dept) {
                  return DropdownMenuItem<String>(
                    value: dept['id'].toString(),
                    child: Text(dept['name'] ?? 'Unknown'),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedDepartmentId = value);
                },
                validator: (value) =>
                    value == null ? 'يرجى اختيار القسم' : null,
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFF1E88E5),
                  foregroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('التالي', style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
