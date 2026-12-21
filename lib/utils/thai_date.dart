const _thaiMonths = <String>[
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

String thaiDateLabel(DateTime date) {
  return '${date.day} ${_thaiMonths[date.month - 1]} ${date.year}';
}

String thaiDateTimeLabel(DateTime date) {
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${thaiDateLabel(local)} $hour:$minute น.';
}

/// แปลงค่าที่เก็บใน started_at กลับเป็นข้อความวันที่แบบไทย
/// ถ้าไม่ใช่ ISO 8601 ก็คืนค่าเดิมไปเลย
String thaiDateLabelFromStored(String value) {
  final parsed = DateTime.tryParse(value);
  return parsed == null ? value : thaiDateLabel(parsed);
}
