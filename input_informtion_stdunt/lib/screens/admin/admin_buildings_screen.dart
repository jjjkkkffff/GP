import 'package:flutter/material.dart';
import 'package:input_informtion_stdunt/services/firebase_service.dart';

import 'package:input_informtion_stdunt/models/admin_model.dart';
class AdminBuildingsScreen extends StatefulWidget {
  final Admin? admin;
  const AdminBuildingsScreen({super.key, this.admin});

  @override
  State<AdminBuildingsScreen> createState() => _AdminBuildingsScreenState();
}

class _AdminBuildingsScreenState extends State<AdminBuildingsScreen> {
  List<Map<String, dynamic>> _buildings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBuildings();
  }

  Future<void> _fetchBuildings() async {
    try {
      final query = await FirebaseService.db.collection('buildings').orderBy('name').get();
      final data = query.docs.map((d) {
        final map = d.data();
        map['id'] = d.id;
        return map;
      }).toList();
      setState(() {
        _buildings = data;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _addBuilding() async {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة مبنى'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'اسم المبنى / القاعة'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                await FirebaseService.db.collection('buildings').add({
                  'name': controller.text,
                });
                if (context.mounted) {
                  Navigator.pop(context);
                }
                _fetchBuildings();
              }
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteBuilding(dynamic id) async {
    try {
      await FirebaseService.db.collection('buildings').doc(id.toString()).delete();
      _fetchBuildings();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة المباني والقاعات'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addBuilding,
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _buildings.length,
              itemBuilder: (context, index) {
                final b = _buildings[index];
                return ListTile(
                  title: Text(b['name']),
                  leading: const Icon(Icons.business),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteBuilding(b['id']),
                  ),
                );
              },
            ),
    );
  }
}
