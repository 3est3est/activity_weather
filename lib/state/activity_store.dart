import 'package:flutter/foundation.dart';

import '../models/activity.dart';

class ActivityStore extends ChangeNotifier {
  final List<Activity> _items = [];
  int _nextId = 1;

  List<Activity> get items => List.unmodifiable(_items);

  void add(String title, String date, String detail) {
    _items.add(
      Activity(id: '${_nextId++}', title: title, date: date, detail: detail),
    );
    notifyListeners();
  }

  void updateById(String id, String title, String date, String detail) {
    final index = _items.indexWhere((activity) => activity.id == id);
    if (index < 0) return;

    _items[index] = Activity(id: id, title: title, date: date, detail: detail);
    notifyListeners();
  }

  void removeById(String id) {
    final index = _items.indexWhere((activity) => activity.id == id);
    if (index < 0) return;

    _items.removeAt(index);
    notifyListeners();
  }

  void clear() {
    if (_items.isEmpty) return;

    _items.clear();
    notifyListeners();
  }
}

/// จำลองการบันทึก: รอ 1 วินาที แล้วคืนผล
/// fail = false → สำเร็จ, fail = true → ผิดพลาด
Future<void> fakeSubmit({required bool fail}) async {
  await Future.delayed(const Duration(seconds: 1));
  if (fail) {
    throw Exception('บันทึกไม่สำเร็จ');
  }
}
