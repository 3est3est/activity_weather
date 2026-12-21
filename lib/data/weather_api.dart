import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/weather_snapshot.dart';

class WeatherApi {
  WeatherApi({this.client, this.timeout = const Duration(seconds: 10)});

  /// ไคลเอนต์สำหรับเทสต์ ค่าปกติเป็น null แล้วใช้ http.get
  final http.Client? client;
  final Duration timeout;

  Future<WeatherSnapshot> fetch({
    required double latitude,
    required double longitude,
    required String apiKey,
  }) async {
    final uri = Uri.https('api.openweathermap.org', '/data/2.5/weather', {
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'appid': apiKey,
      'units': 'metric',
    });
    final request = client?.get(uri) ?? http.get(uri);
    final response = await request.timeout(timeout);
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected JSON object');
    }
    return WeatherSnapshot.fromJson(data);
  }
}
