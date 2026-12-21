import 'package:material_ui/material_ui.dart';

import '../data/city_catalog.dart';
import '../data/weather_api.dart';
import '../data/weather_cache_repository.dart';
import '../widgets/weather_panel.dart';

class WeatherPage extends StatelessWidget {
  const WeatherPage({
    super.key,
    required this.city,
    required this.apiKey,
    this.weatherApi,
    this.weatherCache,
  });

  final City city;
  final String apiKey;

  /// ใช้ส่ง API จำลองในเทสต์ ค่าปกติเป็น null แล้ว WeatherPanel สร้างเอง
  final WeatherApi? weatherApi;
  final WeatherCacheRepository? weatherCache;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('ข้อมูลอากาศ')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(city.name, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                      'Latitude: ${city.latitude}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      'Longitude: ${city.longitude}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    WeatherPanel(
                      cityKey: city.key,
                      cityName: city.name,
                      latitude: city.latitude,
                      longitude: city.longitude,
                      apiKey: apiKey,
                      api: weatherApi,
                      cache: weatherCache,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
