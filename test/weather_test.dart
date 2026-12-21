import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:activity_weather/data/weather_api.dart';
import 'package:activity_weather/models/weather_snapshot.dart';
import 'package:activity_weather/screens/city_catalog_page.dart';
import 'package:activity_weather/screens/weather_page.dart';
import 'package:activity_weather/theme/app_theme.dart';
import 'package:activity_weather/widgets/weather_panel.dart';

String _validBody({double temperature = 29.38}) => jsonEncode({
  'coord': {'lon': 102.102, 'lat': 14.9707},
  'weather': [
    {'id': 804, 'main': 'Clouds', 'description': 'overcast clouds'},
  ],
  'main': {'temp': temperature},
  'dt': 1797609142,
});

Widget _panelApp(WeatherPanel panel) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: panel),
  ),
);

void main() {
  test('WeatherApi มี timeout ตั้งต้น 10 วินาที', () {
    expect(WeatherApi().timeout, const Duration(seconds: 10));
  });

  test('WeatherSnapshot.fromJson อ่านค่าครบและแปลง dt เป็น UTC', () {
    final json = jsonDecode(_validBody()) as Map<String, dynamic>;
    final snapshot = WeatherSnapshot.fromJson(json);

    expect(snapshot.latitude, 14.9707);
    expect(snapshot.longitude, 102.102);
    expect(snapshot.temperature, 29.38);
    expect(snapshot.description, 'overcast clouds');
    expect(snapshot.observedAtUtc.isUtc, isTrue);
    expect(snapshot.observedAtUtc.millisecondsSinceEpoch, 1797609142000);
  });

  test('WeatherApi.fetch ส่งพิกัดกับ key ไปที่ OpenWeatherMap', () async {
    late Uri captured;
    final api = WeatherApi(
      client: MockClient((request) async {
        captured = request.url;
        return http.Response(_validBody(), 200);
      }),
    );

    final snapshot = await api.fetch(
      latitude: 14.97066,
      longitude: 102.10196,
      apiKey: 'test-key',
    );

    expect(captured.host, 'api.openweathermap.org');
    expect(captured.path, '/data/2.5/weather');
    expect(captured.queryParameters, {
      'lat': '14.97066',
      'lon': '102.10196',
      'appid': 'test-key',
      'units': 'metric',
    });
    expect(snapshot.temperature, 29.38);
  });

  test(
    'WeatherApi.fetch โยน HttpException เมื่อ status เป็น 401 หรือ 429',
    () async {
      for (final status in [401, 429]) {
        final api = WeatherApi(
          client: MockClient((_) async => http.Response('{}', status)),
        );

        await expectLater(
          api.fetch(
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
          ),
          throwsA(
            isA<HttpException>().having(
              (error) => error.message,
              'message',
              'HTTP $status',
            ),
          ),
        );
      }
    },
  );

  test(
    'WeatherApi.fetch โยน FormatException เมื่อข้อมูลไม่ครบหรือชนิดผิด',
    () async {
      final invalidBodies = [
        jsonEncode({
          'coord': {'lat': 14.9707, 'lon': 102.102},
          'weather': [
            {'description': 'overcast clouds'},
          ],
          'dt': 1797609142,
        }),
        jsonEncode({
          'coord': {'lat': 14.9707, 'lon': 102.102},
          'weather': [
            {'description': 'overcast clouds'},
          ],
          'main': {'temp': 'hot'},
          'dt': 1797609142,
        }),
        jsonEncode({
          'coord': {'lat': 14.9707, 'lon': 102.102},
          'weather': <Object>[],
          'main': {'temp': 29.38},
          'dt': 1797609142,
        }),
        '[]',
      ];

      for (final body in invalidBodies) {
        final api = WeatherApi(
          client: MockClient((_) async => http.Response(body, 200)),
        );

        await expectLater(
          api.fetch(
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
          ),
          throwsA(isA<FormatException>()),
        );
      }
    },
  );

  testWidgets(
    'ข้อมูลถูกต้องแสดง loading แล้วตามด้วยเมือง อุณหภูมิ และสภาพอากาศ',
    (tester) async {
      final completer = Completer<http.Response>();
      final api = WeatherApi(client: MockClient((_) => completer.future));

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'nakhon-ratchasima',
            cityName: 'Nakhon Ratchasima (Korat)',
            latitude: 14.97066,
            longitude: 102.10196,
            apiKey: 'test-key',
            api: api,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('โหลดข้อมูลอากาศ'), findsNothing);

      completer.complete(http.Response(_validBody(), 200));
      await tester.pumpAndSettle();

      expect(
        find.text('Nakhon Ratchasima (Korat): 29.38 °C · overcast clouds'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets('ข้อมูลไม่ครบแสดงข้อความผิดพลาดและหยุด loading', (tester) async {
    final api = WeatherApi(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'coord': {'lat': 14.9707, 'lon': 102.102},
            'weather': [
              {'description': 'overcast clouds'},
            ],
            'dt': 1797609142,
          }),
          200,
        ),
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
        ),
      ),
    );

    await tester.tap(find.text('โหลดข้อมูลอากาศ'));
    await tester.pumpAndSettle();

    expect(find.text('ข้อมูลอากาศไม่ถูกต้อง'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('ลองใหม่'), findsOneWidget);
  });

  testWidgets('HTTP 429 แสดงข้อความผิดพลาดพร้อมสถานะและหยุด loading', (
    tester,
  ) async {
    final api = WeatherApi(
      client: MockClient((_) async => http.Response('{}', 429)),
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
        ),
      ),
    );

    await tester.tap(find.text('โหลดข้อมูลอากาศ'));
    await tester.pumpAndSettle();

    expect(find.text('บริการตอบกลับข้อผิดพลาด: HTTP 429'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
    'ออฟไลน์และไม่มี cache แจ้งว่าไม่มีข้อมูลที่บันทึกไว้และหยุด loading',
    (tester) async {
      final api = WeatherApi(
        client: MockClient((_) async => throw const SocketException('offline')),
      );

      await tester.pumpWidget(
        _panelApp(
          WeatherPanel(
            cityKey: 'chiang-mai',
            cityName: 'Chiang Mai',
            latitude: 18.79038,
            longitude: 98.98468,
            apiKey: 'test-key',
            api: api,
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'ไม่มีข้อมูลที่บันทึกไว้ของ Chiang Mai จึงไม่สามารถแสดงข้อมูลเมืองนี้ได้',
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'timeout และไม่มี cache แจ้งว่าไม่มีข้อมูลที่บันทึกไว้และหยุด loading',
    (tester) async {
      final pending = Completer<http.Response>();
      final api = WeatherApi(
        client: MockClient((_) => pending.future),
        timeout: const Duration(milliseconds: 10),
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
          ),
        ),
      );

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 20));

      expect(
        find.text(
          'ไม่มีข้อมูลที่บันทึกไว้ของ Bangkok จึงไม่สามารถแสดงข้อมูลเมืองนี้ได้',
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets('ไม่มี API key แสดงข้อความและไม่ยิง request', (tester) async {
    var requested = false;
    final api = WeatherApi(
      client: MockClient((_) async {
        requested = true;
        return http.Response(_validBody(), 200);
      }),
    );

    await tester.pumpWidget(
      _panelApp(
        WeatherPanel(
          cityKey: 'bangkok',
          cityName: 'Bangkok',
          latitude: 13.75398,
          longitude: 100.50144,
          apiKey: '',
          api: api,
        ),
      ),
    );

    expect(
      find.text('ยังไม่ได้ตั้งค่า OWM_API_KEY สำหรับดึงข้อมูลอากาศ'),
      findsOneWidget,
    );
    expect(find.text('โหลดข้อมูลอากาศ'), findsNothing);
    expect(requested, isFalse);
  });

  testWidgets(
    'กดดูอากาศจาก City Catalog แล้วเปิดหน้า WeatherPage ของเมืองนั้น',
    (tester) async {
      late Uri captured;
      final api = WeatherApi(
        client: MockClient((request) async {
          captured = request.url;
          return http.Response(_validBody(), 200);
        }),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: CityCatalogPage(weatherApi: api, apiKey: 'test-key'),
        ),
      );

      expect(find.byType(WeatherPanel), findsNothing);
      expect(find.text('ดูอากาศ'), findsWidgets);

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
      expect(openButton, findsOneWidget);

      await tester.ensureVisible(openButton);
      await tester.pumpAndSettle();
      await tester.tap(openButton);
      await tester.pumpAndSettle();

      expect(find.byType(WeatherPage), findsOneWidget);
      expect(find.byType(WeatherPanel), findsOneWidget);
      expect(find.text('Nakhon Ratchasima (Korat)'), findsOneWidget);
      expect(find.text('Latitude: 14.97066'), findsOneWidget);
      expect(find.text('Longitude: 102.10196'), findsOneWidget);

      await tester.tap(find.text('โหลดข้อมูลอากาศ'));
      await tester.pumpAndSettle();

      expect(captured.queryParameters['lat'], '14.97066');
      expect(captured.queryParameters['lon'], '102.10196');
      expect(
        find.text('Nakhon Ratchasima (Korat): 29.38 °C · overcast clouds'),
        findsOneWidget,
      );
    },
  );
}
