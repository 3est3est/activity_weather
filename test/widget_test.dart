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

  await _tapSave(tester, 'บันทึกฉบับร่าง');
}

/// กดปุ่มบันทึกแล้วรอผลจำลอง 1 วินาที พร้อมช่วงโชว์สถานะสำเร็จอีก 1 วินาที
Future<void> _tapSave(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// เปิดฟอร์มเพิ่มกิจกรรมและเติมข้อมูลให้พร้อมบันทึก
Future<void> _openFilledForm(WidgetTester tester) async {
  await tester.tap(find.text('เพิ่มกิจกรรม'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).first, 'ทดสอบ');
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('เดินเล่น').last);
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
    await _tapSave(tester, 'บันทึก');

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

  testWidgets('กดบันทึกแล้วรอ สำเร็จ และกลับหน้ารายการ', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp(store: ActivityStore()));
    await _openFilledForm(tester);

    await tester.tap(find.text('บันทึกฉบับร่าง'));
    await tester.pump();

    expect(find.text('กำลังรอผล...'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'บันทึกฉบับร่าง'),
          )
          .onPressed,
      isNull,
    );

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.text('บันทึกสำเร็จ'), findsOneWidget);
    expect(find.text('กำลังรอผล...'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'บันทึกฉบับร่าง'),
          )
          .onPressed,
      isNotNull,
    );

    // หน่วงให้เห็นสถานะสำเร็จก่อน แล้วค่อยกลับหน้ารายการ
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('ทดสอบ'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5)); // ปล่อย snackbar หมดอายุ
  });

  testWidgets('กดบันทึกแล้วไม่สำเร็จ ค้างที่ฟอร์มและกดซ้ำได้', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp(store: ActivityStore()));
    await _openFilledForm(tester);

    await tester.tap(find.text('จำลองให้บันทึกไม่สำเร็จ'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('บันทึกฉบับร่าง'));
    await tester.pump();
    expect(find.text('กำลังรอผล...'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('บันทึกไม่สำเร็จ'), findsOneWidget);
    expect(find.text('กำลังรอผล...'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'บันทึกฉบับร่าง'),
          )
          .onPressed,
      isNotNull,
    );

    await tester.pump(const Duration(seconds: 5)); // ปล่อย snackbar หมดอายุ
  });

  testWidgets('กดซ้ำระหว่างรอไม่ทำงานซ้ำ', (WidgetTester tester) async {
    await tester.pumpWidget(MyApp(store: ActivityStore()));
    await _openFilledForm(tester);

    await tester.tap(find.text('บันทึกฉบับร่าง'));
    await tester.pump();
    await tester.tap(find.text('บันทึกฉบับร่าง'), warnIfMissed: false);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('ทดสอบ'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5)); // ปล่อย snackbar หมดอายุ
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
