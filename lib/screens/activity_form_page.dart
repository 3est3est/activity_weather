import 'package:flutter/material.dart';

import '../models/activity.dart';

class ActivityFormPage extends StatefulWidget {
  const ActivityFormPage({super.key, this.initial});

  /// null = เพิ่มรายการใหม่, มีค่า = แก้ไขรายการเดิม
  final Activity? initial;

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  static const _categories = <String>[
    'เดินเล่น',
    'ออกกำลังกาย',
    'อ่านหนังสือ',
    'อื่น ๆ',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();

  String? _category;

  @override
  void initState() {
    super.initState();

    final initial = widget.initial;
    if (initial == null) return;

    _titleController.text = initial.title;

    final parts = initial.detail.split(' · ');
    if (_categories.contains(parts.first)) {
      _category = parts.first;
      _noteController.text = parts.length > 1
          ? parts.sublist(1).join(' · ')
          : '';
    } else {
      _noteController.text = initial.detail;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  static const _thaiMonths = <String>[
    'ม.ค.',
    'ก.พ.',
    'มี.ค.',
    'เม.ย.',
    'พ.ค.',
    'มิ.ย.',
    'ก.ค.',
    'ส.ค.',
    'ก.ย.',
    'ต.ค.',
    'พ.ย.',
    'ธ.ค.',
  ];

  String _todayLabel() {
    final now = DateTime.now();
    return '${now.day} ${_thaiMonths[now.month - 1]} ${now.year}';
  }

  void _submitDraft() {
    if (!_formKey.currentState!.validate()) return; // ตรวจทุกช่องพร้อมกัน

    final note = _noteController.text.trim();

    Navigator.pop(context, <String, String>{
      'title': _titleController.text.trim(),
      'date': widget.initial?.date ?? _todayLabel(),
      'detail': note.isEmpty ? _category! : '$_category · $note',
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initial != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'แก้ไขกิจกรรม' : 'เพิ่มกิจกรรม')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'ชื่อกิจกรรม',
                hintText: 'เช่น เดินเล่น',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final title = (value ?? '').trim();
                if (title.isEmpty) return 'กรุณาใส่ชื่อกิจกรรม';
                if (title.length > 60) return 'ชื่อต้องไม่เกิน 60 ตัวอักษร';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'หมวดหมู่',
                border: OutlineInputBorder(),
              ),
              items: _categories
                  .map(
                    (category) => DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _category = value),
              validator: (value) => value == null ? 'กรุณาเลือกหมวดหมู่' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'หมายเหตุ (ไม่บังคับ)',
                hintText: 'เช่น วิ่ง 30 นาที',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) {
                final note = (value ?? '').trim();
                if (note.length > 240) {
                  return 'หมายเหตุต้องไม่เกิน 240 ตัวอักษร';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitDraft,
              child: Text(isEditing ? 'บันทึก' : 'บันทึกฉบับร่าง'),
            ),
          ],
        ),
      ),
    );
  }
}
