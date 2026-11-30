import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:activity_weather/main.dart';
import 'package:activity_weather/state/activity_store.dart';

Future<void> _addActivity(
  WidgetTester tester,
  String title,
  String category,
) async {
  await tester.tap(find.text('เพิ่มกิจกรรม'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextFormField).first, title);
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(category).last);
  await tester.pumpAndSettle();

  await tester.tap(find.text('บันทึกฉบับร่าง'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('เปิดแอปแล้วยังไม่มีรายการ', (WidgetTester tester) async {
    await tester.pumpWidget(MyApp(store: ActivityStore()));

    expect(find.text('ยังไม่มีรายการ'), findsOneWidget);
  });

  testWidgets('เพิ่ม แก้ และลบจากหน้ารายการ', (WidgetTester tester) async {
    await tester.pumpWidget(MyApp(store: ActivityStore()));

    await _addActivity(tester, 'เดินเล่น', 'เดินเล่น');
    await _addActivity(tester, 'อ่านหนังสือ', 'อ่านหนังสือ');

    expect(find.text('เดินเล่น'), findsOneWidget);
    expect(find.text('อ่านหนังสือ'), findsOneWidget);

    // แก้ไขแถวแรกผ่านฟอร์ม
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('แก้ไข'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'เดินเล่นในสวน');
    await tester.tap(find.text('บันทึก'));
    await tester.pumpAndSettle();

    expect(find.text('เดินเล่นในสวน'), findsOneWidget);
    expect(find.text('อ่านหนังสือ'), findsOneWidget);

    // ลบแถวที่สอง
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ลบ'));
    await tester.pumpAndSettle();

    expect(find.text('อ่านหนังสือ'), findsNothing);
    expect(find.text('เดินเล่นในสวน'), findsOneWidget);
  });

  test('เพิ่ม แก้ และลบด้วย id', () {
    final store = ActivityStore();

    store.add('เดินเล่น', '21 ต.ค. 2026', 'เดินในสวน');
    store.add('อ่านหนังสือ', '23 ต.ค. 2026', 'อ่าน 20 นาที');
    expect(store.items.length, 2);

    final firstId = store.items.first.id;
    store.updateById(firstId, 'เดินเล่นในสวน', '21 ต.ค. 2026', 'เดินในสวน');
    expect(store.items.first.title, 'เดินเล่นในสวน');
    expect(store.items.last.title, 'อ่านหนังสือ');

    store.removeById(store.items.last.id);
    expect(store.items.length, 1);
    expect(store.items.single.title, 'เดินเล่นในสวน');
  });
}
