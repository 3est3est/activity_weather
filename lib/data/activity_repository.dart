import 'package:sqflite/sqflite.dart';

Future<List<Map<String, Object?>>> listActivities(
  Database db,
  String currentUserId,
) async {
  return db.query(
    'activities',
    where: 'user_id = ?',
    whereArgs: [currentUserId],
    orderBy: 'started_at DESC',
  );
}

Future<int> createActivity(
  Database db,
  Map<String, Object?> values,
  String currentUserId,
) {
  return db.insert('activities', {...values, 'user_id': currentUserId});
}

Future<int> updateActivity(
  Database db,
  int id,
  Map<String, Object?> values,
  String currentUserId,
) {
  final data = Map<String, Object?>.from(values)..remove('user_id');
  return db.update(
    'activities',
    data,
    where: 'id = ? AND user_id = ?',
    whereArgs: [id, currentUserId],
  );
}

Future<int> deleteActivity(Database db, int id, String currentUserId) {
  return db.delete(
    'activities',
    where: 'id = ? AND user_id = ?',
    whereArgs: [id, currentUserId],
  );
}
