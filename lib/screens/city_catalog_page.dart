import 'package:material_ui/material_ui.dart';

import '../data/city_catalog.dart';
import '../theme/app_theme.dart';

class CityCatalogPage extends StatelessWidget {
  const CityCatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('แคตตาล็อกเมือง')),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          itemCount: cities.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) => _CityCard(city: cities[index]),
        ),
      ),
    );
  }
}

class _CityCard extends StatelessWidget {
  const _CityCard({required this.city});

  final City city;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final inRange =
        city.latitude >= -90 &&
        city.latitude <= 90 &&
        city.longitude >= -180 &&
        city.longitude <= 180;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(city.name, style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            Text(
              'Latitude: ${city.latitude}',
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              'Longitude: ${city.longitude}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            Text(
              'แหล่งอ้างอิง: ${city.sourceUrl}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (city.referenceUrl.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                'แหล่งเทียบ: ${city.referenceUrl}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  inRange ? Icons.check_circle_rounded : Icons.error_rounded,
                  size: 18,
                  color: inRange ? successColor : scheme.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    inRange
                        ? 'พิกัดอยู่ในช่วงที่ถูกต้อง'
                        : 'พิกัดอยู่นอกช่วงที่ถูกต้อง',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: inRange ? successColor : scheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
