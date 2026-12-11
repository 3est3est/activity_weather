import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../data/activity_repository.dart';
import '../models/activity.dart';
import '../utils/thai_date.dart';

class ActivityStore extends ChangeNotifier {
  ActivityStore({this.database, this.userId});

  final Database? database;
  final String? userId;

  final List<Activity> _items = [];
  int _nextId = 1;

  List<Activity> get items => List.unmodifiable(_items);

  /// โหลดรายการของเจ้าของบัญชีปัจจุบันจาก SQLite
  Future<void> load() async {
    final db = database;
    final ownerId = userId;
    if (db == null || ownerId == null) return;

    final rows = await listActivities(db, ownerId);
    _items
      ..clear()
      ..addAll(rows.map(_toActivity));
    notifyListeners();
  }

  Future<void> add(String title, String date, String detail) async {
    final db = database;
    final ownerId = userId;

    if (db != null && ownerId != null) {
      final startedAt = DateTime.now().toIso8601String();
      final id = await createActivity(db, {
        'title': title,
        'category': _categoryOf(detail),
        'started_at': startedAt,
        'note': _noteOf(detail),
      }, ownerId);
      _items.insert(
        0,
        Activity(
          id: '$id',
          title: title,
          date: thaiDateLabelFromStored(startedAt),
          detail: detail,
        ),
      );
    } else {
      _items.add(
        Activity(id: '${_nextId++}', title: title, date: date, detail: detail),
      );
    }

    notifyListeners();
  }

  Future<void> updateById(
    String id,
    String title,
    String date,
    String detail,
  ) async {
    final index = _items.indexWhere((activity) => activity.id == id);
    final db = database;
    final ownerId = userId;

    if (db != null && ownerId != null) {
      await updateActivity(db, int.parse(id), {
        'title': title,
        'category': _categoryOf(detail),
        'note': _noteOf(detail),
      }, ownerId);
    }

    if (index < 0) return;

    _items[index] = Activity(
      id: id,
      title: title,
      date: db != null ? _items[index].date : date,
      detail: detail,
    );
    notifyListeners();
  }

  Future<void> removeById(String id) async {
    final db = database;
    final ownerId = userId;

    if (db != null && ownerId != null) {
      await deleteActivity(db, int.parse(id), ownerId);
    }

    final index = _items.indexWhere((activity) => activity.id == id);
    if (index < 0) return;

    _items.removeAt(index);
    notifyListeners();
  }

  /// ล้างเฉพาะรายการในหน่วยความจำ ไม่แตะข้อมูลในฐานข้อมูล
  void clear() {
    if (_items.isEmpty) return;

    _items.clear();
    notifyListeners();
  }
}

Activity _toActivity(Map<String, Object?> row) {
  final category = row['category'] as String? ?? '';
  final note = row['note'] as String?;
  return Activity(
    id: '${row['id']}',
    title: row['title'] as String? ?? '',
    date: thaiDateLabelFromStored(row['started_at'] as String? ?? ''),
    detail: note == null || note.isEmpty ? category : '$category · $note',
  );
}

String _categoryOf(String detail) {
  return detail.split(' · ').first;
}

String? _noteOf(String detail) {
  final parts = detail.split(' · ');
  return parts.length > 1 ? parts.sublist(1).join(' · ') : null;
}

/// จำลองการบันทึก: รอ 1 วินาที แล้วคืนผล
/// fail = false → สำเร็จ, fail = true → ผิดพลาด
Future<void> fakeSubmit({required bool fail}) async {
  await Future.delayed(const Duration(seconds: 1));
  if (fail) {
    throw Exception('บันทึกไม่สำเร็จ');
  }
}
