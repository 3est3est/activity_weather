import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:activity_weather/data/activity_database.dart';
import 'package:activity_weather/data/city_catalog.dart';
import 'package:activity_weather/data/weather_api.dart';
import 'package:activity_weather/data/weather_cache_repository.dart';
import 'package:activity_weather/models/weather_snapshot.dart';
import 'package:activity_weather/screens/city_catalog_page.dart';
import 'package:activity_weather/theme/app_theme.dart';
import 'package:activity_weather/utils/thai_date.dart';
import 'package:activity_weather/widgets/weather_panel.dart';

String _validBody({double temperature = 29.38}) => jsonEncode({
  'coord': {'lon': 102.102, 'lat': 14.9707},
  'weather': [
    {'id': 804, 'main': 'Clouds', 'description': 'overcast clouds'},
  ],
  'main': {'temp': temperature},
  'dt': 1797609142,
});

Future<Database> _openDb() => openActivityDatabase(
  factory: databaseFactoryFfiNoIsolate,
  path: inMemoryDatabasePath,
);

WeatherSnapshot _nakhonSnapshot({
  double temperature = 27.17,
  String description = 'broken clouds',
}) => WeatherSnapshot(
  latitude: 14.9707,
  longitude: 102.102,
  temperature: temperature,
  description: description,
  observedAtUtc: DateTime.utc(2026, 12, 21, 3, 0),
);

Widget _panelApp(WeatherPanel panel) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: panel),
  ),
);

class _FailingCacheRepository extends WeatherCacheRepository {
  _FailingCacheRepository(super.db);

  @override
  Future<void> save({
    required String cityKey,
    required String cityName,
    required WeatherSnapshot snapshot,
    required DateTime fetchedAtUtc,
  }) async {
    throw Exception('disk full');
  }
}

void main() {
  setUpAll(sqfliteFfiInit);

  group('ฐานข้อมูลและ repository', () {
    test(
      'สร้างฐานข้อมูลใหม่ version 2 มีตาราง activities และ weather_cache',
      () async {
        final db = await _openDb();
        addTearDown(db.close);

        expect(await db.getVersion(), 2);
        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
        );
        final names = tables.map((row) => row['name']).toSet();
        expect(names, containsAll(['activities', 'weather_cache']));

        final columns = await db.rawQuery('PRAGMA table_info(weather_cache)');
        expect(columns.map((row) => row['name']).toList(), [
          'city_key',
          'city_name',
          'latitude',
          'longitude',
          'temperature',
          'description',
          'observed_at_utc',
          'fetched_at_utc',
        ]);
      },
    );

    test(
      'upgrade จาก version 1 เพิ่ม weather_cache และเก็บกิจกรรมเดิม',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'activity_weather_cache_',
        );
        addTearDown(() => tempDir.delete(recursive: true));
        final path = '${tempDir.path}/old.db';

        final oldDb = await databaseFactoryFfiNoIsolate.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: 1,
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
            },
          ),
        );
        await oldDb.insert('activities', {
          'user_id': 'user-1',
          'title': 'เดินเล่น',
          'category': 'เดินเล่น',
          'started_at': '2026-12-01T00:00:00.000Z',
          'note': null,
        });
        await oldDb.close();

        final db = await openActivityDatabase(
          factory: databaseFactoryFfiNoIsolate,
          path: path,
        );
        addTearDown(db.close);

        expect(await db.getVersion(), 2);
        final activities = await db.query('activities');
        expect(activities, hasLength(1));
        expect(activities.single['title'], 'เดินเล่น');

        final repo = WeatherCacheRepository(db);
        await repo.save(
          cityKey: 'nakhon-ratchasima',
          cityName: 'Nakhon Ratchasima (Korat)',
          snapshot: _nakhonSnapshot(),
          fetchedAtUtc: DateTime.utc(2026, 12, 21, 3, 30),
        );
        expect(await repo.read('nakhon-ratchasima'), isNotNull);
      },
    );

    test('บันทึก อ่าน เขียนทับ และอ่านเมืองที่ไม่มี cache', () async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      final fetchedAt = DateTime.utc(2026, 12, 21, 3, 30, 5);

      await repo.save(
        cityKey: 'nakhon-ratchasima',
        cityName: 'Nakhon Ratchasima (Korat)',
        snapshot: _nakhonSnapshot(),
        fetchedAtUtc: fetchedAt,
      );

      final cached = await repo.read('nakhon-ratchasima');
      expect(cached, isNotNull);
      expect(cached!.cityKey, 'nakhon-ratchasima');
      expect(cached.cityName, 'Nakhon Ratchasima (Korat)');
      expect(cached.snapshot.latitude, 14.9707);
      expect(cached.snapshot.longitude, 102.102);
      expect(cached.snapshot.temperature, 27.17);
      expect(cached.snapshot.description, 'broken clouds');
      expect(cached.snapshot.observedAtUtc.isUtc, isTrue);
      expect(cached.fetchedAtUtc, fetchedAt);
      expect(await repo.read('bangkok'), isNull);

      await repo.save(
        cityKey: 'nakhon-ratchasima',
        cityName: 'Nakhon Ratchasima (Korat)',
        snapshot: _nakhonSnapshot(temperature: 30.25, description: 'clear sky'),
        fetchedAtUtc: DateTime.utc(2026, 12, 21, 4),
      );

      final replaced = await repo.read('nakhon-ratchasima');
      expect(replaced!.snapshot.temperature, 30.25);
      expect(replaced.snapshot.description, 'clear sky');
      final rows = await db.query('weather_cache');
      expect(rows, hasLength(1));
      expect(rows.single['observed_at_utc'], '2026-12-21T03:00:00.000Z');
      expect(rows.single['fetched_at_utc'], '2026-12-21T04:00:00.000Z');
    });

    test('แถวที่เวลาเสียอ่านไม่ได้คืน null', () async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      await db.insert('weather_cache', {
        'city_key': 'bangkok',
        'city_name': 'Bangkok',
        'latitude': 13.75398,
        'longitude': 100.50144,
        'temperature': 31.5,
        'description': 'clear sky',
        'observed_at_utc': '2026-12-21T03:00:00.000Z',
        'fetched_at_utc': 'not-a-date',
      });

      expect(await repo.read('bangkok'), isNull);
    });

    test('key ของเมืองใน City Catalog ไม่ซ้ำกัน', () {
      final keys = cities.map((city) => city.key).toList();
      expect(keys.toSet(), hasLength(keys.length));
      expect(keys, containsAll(['bangkok', 'chiang-mai', 'nakhon-ratchasima']));
    });
  });

  group('WeatherPanel กับ cache', () {
    testWidgets('ดึงสำเร็จบันทึก cache และแสดงข้อมูลสดโดยไม่มีป้าย cache', (
      tester,
    ) async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      final fixedNow = DateTime.utc(2026, 12, 21, 3, 30);
      final api = WeatherApi(
        client: MockClient((_) async => http.Response(_validBody(), 200)),
      );

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'nakhon-ratchasima',
            cityName: 'Nakhon Ratchasima (Korat)',
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
            api: api,
            cache: repo,
            now: () => fixedNow,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      expect(
        find.text('Nakhon Ratchasima (Korat): 29.38 °C · overcast clouds'),
        findsOneWidget,
      );
      expect(find.textContaining('ดึงข้อมูลล่าสุด'), findsNothing);
      expect(find.text('บันทึกข้อมูลลงเครื่องไม่สำเร็จ'), findsNothing);

      final cached = await repo.read('nakhon-ratchasima');
      expect(cached, isNotNull);
      expect(cached!.cityName, 'Nakhon Ratchasima (Korat)');
      expect(cached.snapshot.temperature, 29.38);
      expect(cached.snapshot.description, 'overcast clouds');
      expect(
        cached.snapshot.observedAtUtc.millisecondsSinceEpoch,
        1797609142000,
      );
      expect(cached.fetchedAtUtc, fixedNow);
    });

    testWidgets('ออฟไลน์แล้วมี cache แสดงป้าย เวลา และหยุด loading', (
      tester,
    ) async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      final fetchedAt = DateTime.utc(2026, 12, 21, 3, 30);
      await repo.save(
        cityKey: 'nakhon-ratchasima',
        cityName: 'Nakhon Ratchasima (Korat)',
        snapshot: _nakhonSnapshot(),
        fetchedAtUtc: fetchedAt,
      );
      final api = WeatherApi(
        client: MockClient((_) async => throw const SocketException('offline')),
      );

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'nakhon-ratchasima',
            cityName: 'Nakhon Ratchasima (Korat)',
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
            api: api,
            cache: repo,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'ข้อมูลที่บันทึกไว้ · ดึงข้อมูลล่าสุด '
          '${thaiDateTimeLabel(fetchedAt)}',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Nakhon Ratchasima (Korat): 27.17 °C · broken clouds'),
        findsOneWidget,
      );
      expect(find.text('เชื่อมต่อไม่ได้'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('timeout แล้วมี cache แสดงข้อมูลที่บันทึกไว้', (tester) async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      await repo.save(
        cityKey: 'nakhon-ratchasima',
        cityName: 'Nakhon Ratchasima (Korat)',
        snapshot: _nakhonSnapshot(),
        fetchedAtUtc: DateTime.utc(2026, 12, 21, 3, 30),
      );
      final pending = Completer<http.Response>();
      final api = WeatherApi(
        client: MockClient((_) => pending.future),
        timeout: const Duration(milliseconds: 10),
      );

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'nakhon-ratchasima',
            cityName: 'Nakhon Ratchasima (Korat)',
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
            api: api,
            cache: repo,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 20));

      expect(
        find.text(
          'ข้อมูลที่บันทึกไว้ · ดึงข้อมูลล่าสุด '
          '${thaiDateTimeLabel(DateTime.utc(2026, 12, 21, 3, 30))}',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Nakhon Ratchasima (Korat): 27.17 °C · broken clouds'),
        findsOneWidget,
      );
      expect(find.text('หมดเวลารอข้อมูล'), findsOneWidget);
      expect(find.text('เชื่อมต่อไม่ได้'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('ออฟไลน์และไม่มี cache แจ้งว่าไม่มีข้อมูลที่บันทึกไว้', (
      tester,
    ) async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      final api = WeatherApi(
        client: MockClient((_) async => throw const SocketException('offline')),
      );

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'bangkok',
            cityName: 'Bangkok',
            latitude: 13.75398,
            longitude: 100.50144,
            apiKey: 'test-key',
            api: api,
            cache: repo,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'ไม่มีข้อมูลที่บันทึกไว้ของ Bangkok จึงไม่สามารถแสดงข้อมูลเมืองนี้ได้',
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('ลองใหม่'), findsOneWidget);
    });

    testWidgets(
      'เปลี่ยนเมืองแล้วไม่แสดงข้อมูลเมืองเดิม และแสดง cache ของเมืองใหม่',
      (tester) async {
        final db = await _openDb();
        addTearDown(db.close);
        final repo = WeatherCacheRepository(db);
        await repo.save(
          cityKey: 'nakhon-ratchasima',
          cityName: 'Nakhon Ratchasima (Korat)',
          snapshot: _nakhonSnapshot(),
          fetchedAtUtc: DateTime.utc(2026, 12, 21, 3, 30),
        );
        await repo.save(
          cityKey: 'bangkok',
          cityName: 'Bangkok',
          snapshot: WeatherSnapshot(
            latitude: 13.75398,
            longitude: 100.50144,
            temperature: 31.5,
            description: 'clear sky',
            observedAtUtc: DateTime.utc(2026, 12, 21, 3, 0),
          ).toSnapshotUtc(),
          fetchedAtUtc: DateTime.utc(2026, 12, 21, 3, 45),
        );
        final api = WeatherApi(
          client: MockClient(
            (_) async => throw const SocketException('offline'),
          ),
        );

        await tester.pumpWidget(
          _panelApp(
            WeatherPanel(
              cityKey: 'nakhon-ratchasima',
              cityName: 'Nakhon Ratchasima (Korat)',
              latitude: 14.97066,
              longitude: 102.10196,
              apiKey: 'test-key',
              api: api,
              cache: repo,
            ),
          ),
        );

        await tester.tap(find.text('โหลดข้อมูลอากาศ'));
        await tester.pumpAndSettle();
        expect(
          find.text('Nakhon Ratchasima (Korat): 27.17 °C · broken clouds'),
          findsOneWidget,
        );

        await tester.pumpWidget(
          _panelApp(
            WeatherPanel(
              cityKey: 'bangkok',
              cityName: 'Bangkok',
              latitude: 13.75398,
              longitude: 100.50144,
              apiKey: 'test-key',
              api: api,
              cache: repo,
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text('Nakhon Ratchasima (Korat): 27.17 °C · broken clouds'),
          findsNothing,
        );
        expect(find.text('โหลดข้อมูลอากาศ'), findsOneWidget);

        await tester.tap(find.text('โหลดข้อมูลอากาศ'));
        await tester.pumpAndSettle();

        expect(find.text('Bangkok: 31.5 °C · clear sky'), findsOneWidget);
        expect(
          find.text('Nakhon Ratchasima (Korat): 27.17 °C · broken clouds'),
          findsNothing,
        );
      },
    );

    testWidgets('เปลี่ยนไปเมืองที่ไม่มี cache ต้องไม่แสดงข้อมูลเมืองเก่า', (
      tester,
    ) async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      await repo.save(
        cityKey: 'nakhon-ratchasima',
        cityName: 'Nakhon Ratchasima (Korat)',
        snapshot: _nakhonSnapshot(),
        fetchedAtUtc: DateTime.utc(2026, 12, 21, 3, 30),
      );
      final api = WeatherApi(
        client: MockClient((_) async => throw const SocketException('offline')),
      );

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'nakhon-ratchasima',
            cityName: 'Nakhon Ratchasima (Korat)',
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
            api: api,
            cache: repo,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'bangkok',
            cityName: 'Bangkok',
            latitude: 13.75398,
            longitude: 100.50144,
            apiKey: 'test-key',
            api: api,
            cache: repo,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'ไม่มีข้อมูลที่บันทึกไว้ของ Bangkok จึงไม่สามารถแสดงข้อมูลเมืองนี้ได้',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Nakhon Ratchasima (Korat): 27.17 °C · broken clouds'),
        findsNothing,
      );
    });

    testWidgets('cache ที่ผิดเมืองหรือพิกัดไม่ตรงถูกปฏิเสธ', (tester) async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      final api = WeatherApi(
        client: MockClient((_) async => throw const SocketException('offline')),
      );

      Future<void> saveRow({
        required String cityName,
        required double lat,
        required double lon,
      }) {
        return repo.save(
          cityKey: 'nakhon-ratchasima',
          cityName: cityName,
          snapshot: WeatherSnapshot(
            latitude: lat,
            longitude: lon,
            temperature: 27.17,
            description: 'broken clouds',
            observedAtUtc: DateTime.utc(2026, 12, 21, 3, 0),
          ),
          fetchedAtUtc: DateTime.utc(2026, 12, 21, 3, 30),
        );
      }

      await saveRow(cityName: 'Bangkok', lat: 13.75398, lon: 100.50144);

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'nakhon-ratchasima',
            cityName: 'Nakhon Ratchasima (Korat)',
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
            api: api,
            cache: repo,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'ไม่มีข้อมูลที่บันทึกไว้ของ Nakhon Ratchasima (Korat) '
          'จึงไม่สามารถแสดงข้อมูลเมืองนี้ได้',
        ),
        findsOneWidget,
      );

      await saveRow(
        cityName: 'Nakhon Ratchasima (Korat)',
        lat: 13.75398,
        lon: 100.50144,
      );
      await tester.tap(find.text('ลองใหม่'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'ไม่มีข้อมูลที่บันทึกไว้ของ Nakhon Ratchasima (Korat) '
          'จึงไม่สามารถแสดงข้อมูลเมืองนี้ได้',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Nakhon Ratchasima (Korat): 27.17 °C · broken clouds'),
        findsNothing,
      );
    });

    testWidgets('บันทึก cache ไม่สำเร็จยังแสดงข้อมูลสดพร้อมแจ้งเตือน', (
      tester,
    ) async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = _FailingCacheRepository(db);
      final api = WeatherApi(
        client: MockClient((_) async => http.Response(_validBody(), 200)),
      );

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'nakhon-ratchasima',
            cityName: 'Nakhon Ratchasima (Korat)',
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
            api: api,
            cache: repo,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      expect(
        find.text('Nakhon Ratchasima (Korat): 29.38 °C · overcast clouds'),
        findsOneWidget,
      );
      expect(find.text('บันทึกข้อมูลลงเครื่องไม่สำเร็จ'), findsOneWidget);
      expect(find.textContaining('ดึงข้อมูลล่าสุด'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('HTTP error ไม่ fallback ไปใช้ cache เดิม', (tester) async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      await repo.save(
        cityKey: 'nakhon-ratchasima',
        cityName: 'Nakhon Ratchasima (Korat)',
        snapshot: _nakhonSnapshot(),
        fetchedAtUtc: DateTime.utc(2026, 12, 21, 3, 30),
      );
      final api = WeatherApi(
        client: MockClient((_) async => http.Response('{}', 401)),
      );

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'nakhon-ratchasima',
            cityName: 'Nakhon Ratchasima (Korat)',
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
            api: api,
            cache: repo,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      expect(find.text('บริการตอบกลับข้อผิดพลาด: HTTP 401'), findsOneWidget);
      expect(find.textContaining('ดึงข้อมูลล่าสุด'), findsNothing);
      expect(
        find.text('Nakhon Ratchasima (Korat): 27.17 °C · broken clouds'),
        findsNothing,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('JSON ผิดไม่ fallback ไปใช้ cache เดิม', (tester) async {
      final db = await _openDb();
      addTearDown(db.close);
      final repo = WeatherCacheRepository(db);
      await repo.save(
        cityKey: 'nakhon-ratchasima',
        cityName: 'Nakhon Ratchasima (Korat)',
        snapshot: _nakhonSnapshot(),
        fetchedAtUtc: DateTime.utc(2026, 12, 21, 3, 30),
      );
      final api = WeatherApi(
        client: MockClient((_) async => http.Response('{"main":{}}', 200)),
      );

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'nakhon-ratchasima',
            cityName: 'Nakhon Ratchasima (Korat)',
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
            api: api,
            cache: repo,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      expect(find.text('ข้อมูลอากาศไม่ถูกต้อง'), findsOneWidget);
      expect(find.textContaining('ดึงข้อมูลล่าสุด'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets(
      'City Catalog ส่ง cache repository ไป WeatherPage และบันทึกแถว',
      (tester) async {
        final db = await _openDb();
        addTearDown(db.close);
        final repo = WeatherCacheRepository(db);
        final api = WeatherApi(
          client: MockClient((_) async => http.Response(_validBody(), 200)),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: CityCatalogPage(
              weatherApi: api,
              weatherCache: repo,
              apiKey: 'test-key',
            ),
          ),
        );

        await tester.scrollUntilVisible(
          find.text('Nakhon Ratchasima (Korat)'),
          300,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();
        final openButton = find.descendant(
          of: find.ancestor(
            of: find.text('Nakhon Ratchasima (Korat)'),
            matching: find.byType(Card),
          ),
          matching: find.text('ดูอากาศ'),
        );
        await tester.ensureVisible(openButton);
        await tester.pumpAndSettle();
        await tester.tap(openButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('โหลดข้อมูลอากาศ'));
        await tester.pumpAndSettle();

        final cached = await repo.read('nakhon-ratchasima');
        expect(cached, isNotNull);
        expect(cached!.snapshot.temperature, 29.38);
      },
    );
  });
}

extension on WeatherSnapshot {
  WeatherSnapshot toSnapshotUtc() => WeatherSnapshot(
    latitude: latitude,
    longitude: longitude,
    temperature: temperature,
    description: description,
    observedAtUtc: observedAtUtc.toUtc(),
  );
}
