import 'package:sqflite/sqflite.dart';

import '../models/weather_snapshot.dart';

class CachedWeather {
  const CachedWeather({
    required this.cityKey,
    required this.cityName,
    required this.snapshot,
    required this.fetchedAtUtc,
  });

  final String cityKey;
  final String cityName;
  final WeatherSnapshot snapshot;
  final DateTime fetchedAtUtc;
}

class WeatherCacheRepository {
  const WeatherCacheRepository(this.db);

  final Database db;

  Future<void> save({
    required String cityKey,
    required String cityName,
    required WeatherSnapshot snapshot,
    required DateTime fetchedAtUtc,
  }) async {
    await db.insert('weather_cache', {
      'city_key': cityKey,
      'city_name': cityName,
      'latitude': snapshot.latitude,
      'longitude': snapshot.longitude,
      'temperature': snapshot.temperature,
      'description': snapshot.description,
      'observed_at_utc': snapshot.observedAtUtc.toUtc().toIso8601String(),
      'fetched_at_utc': fetchedAtUtc.toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<CachedWeather?> read(String cityKey) async {
    final rows = await db.query(
      'weather_cache',
      where: 'city_key = ?',
      whereArgs: [cityKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    try {
      return CachedWeather(
        cityKey: row['city_key'] as String,
        cityName: row['city_name'] as String,
        snapshot: WeatherSnapshot(
          latitude: (row['latitude'] as num).toDouble(),
          longitude: (row['longitude'] as num).toDouble(),
          temperature: (row['temperature'] as num).toDouble(),
          description: row['description'] as String,
          observedAtUtc: DateTime.parse(row['observed_at_utc'] as String)
              .toUtc(),
        ),
        fetchedAtUtc: DateTime.parse(row['fetched_at_utc'] as String).toUtc(),
      );
    } catch (_) {
      return null;
    }
  }
}
