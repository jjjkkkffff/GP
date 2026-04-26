import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:input_informtion_stdunt/models/student_model.dart';
import 'package:qr_flutter/qr_flutter.dart';
// import 'package:image_gallery_saver/image_gallery_saver.dart'; // If we were on mobile, simplified for web/desktop

class QrScreen extends StatelessWidget {
  final Student? student;

  const QrScreen({super.key, this.student});

  @override
  Widget build(BuildContext context) {
    if (student == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('خطأ')),
        body: const Center(child: Text('لا توجد بيانات لعرض رمز QR')),
      );
    }

    // Data to encode
    final String qrData = jsonEncode(student!.toJson());

    // Check Status
    if (student!.status == 'pending') {
      return Scaffold(
        appBar: AppBar(title: const Text('حالة الطلب')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 80,
                  color: Colors.green,
                ),
                const SizedBox(height: 24),
                Text(
                  'تم تقديم طلبك بنجاح ✔️',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.green[800],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'و الان اسحب نموذج تنزيل المواد و سلمه إلى مسجل الكلية لكي يوافقو على طلبك و تحصل على QR Code الخاص بك',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, height: 1.5),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () => context.go('/'),
                  child: const Text('حسنـاً'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // If approved (or anything else for now), show QR
    return Scaffold(
      appBar: AppBar(title: const Text('رمز الاستجابة السريعة')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'رمز الاستجابة السريعة الخاص بك',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'قم بحفظ هذا الرمز للدخول إلى الجامعة',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
              ),
              const SizedBox(height: 32),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    QrImageView(
                      data: qrData,
                      version: QrVersions.auto,
                      size: 250.0,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      student!.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(student!.studentId),
                  ],
                ),
              ),
              const SizedBox(height: 48),

              ElevatedButton.icon(
                onPressed: () {
                  // Save logic would go here.
                  // On web/desktop requires specific handling (e.g. creating a download link or capturing canvas).
                  // For now we show a snackbar.
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم حفظ الرمز بنجاح (محاكاة)'),
                    ),
                  );
                },
                icon: const Icon(Icons.download),
                label: const Text('حفظ الرمز', style: TextStyle(fontSize: 18)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  backgroundColor: const Color(0xFF1E88E5),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
