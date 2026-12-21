import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

Future<void> createWeatherCache(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS weather_cache (
      city_key TEXT PRIMARY KEY,
      city_name TEXT NOT NULL,
      latitude REAL NOT NULL,
      longitude REAL NOT NULL,
      temperature REAL NOT NULL,
      description TEXT NOT NULL,
      observed_at_utc TEXT NOT NULL,
      fetched_at_utc TEXT NOT NULL
    )
  ''');
}

Future<Database> openActivityDatabase({
  DatabaseFactory? factory,
  String? path,
}) async {
  final dbFactory = factory ?? databaseFactory;
  final dbPath =
      path ?? p.join(await dbFactory.getDatabasesPath(), 'activity_weather.db');
  return dbFactory.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
      CREATE TABLE activities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        started_at TEXT NOT NULL,
        note TEXT
      )
    ''');
        await createWeatherCache(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await createWeatherCache(db);
        }
      },
    ),
  );
}
