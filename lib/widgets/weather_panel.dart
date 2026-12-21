import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/weather_api.dart';
import '../data/weather_cache_repository.dart';
import '../models/weather_snapshot.dart';
import '../theme/app_theme.dart';
import '../utils/thai_date.dart';

class WeatherPanel extends StatefulWidget {
  const WeatherPanel({
    super.key,
    required this.cityKey,
    required this.cityName,
    required this.latitude,
    required this.longitude,
    required this.apiKey,
    this.api,
    this.cache,
    this.now,
  });

  final String cityKey;
  final String cityName;
  final double latitude;
  final double longitude;
  final String apiKey;

  /// ใช้ส่ง API จำลองในเทสต์ ค่าปกติเป็น null แล้วสร้าง WeatherApi เอง
  final WeatherApi? api;
  final WeatherCacheRepository? cache;

  /// ใช้กำหนดเวลาที่ดึงในเทสต์ ค่าปกติเป็น null แล้วใช้ DateTime.now()
  final DateTime Function()? now;

  @override
  State<WeatherPanel> createState() => _WeatherPanelState();
}

class _WeatherPanelState extends State<WeatherPanel> {
  bool loading = false;
  String? error;
  WeatherSnapshot? result;
  CachedWeather? cachedResult;
  String? cacheNotice;
  bool saveFailed = false;
  int _requestId = 0;

  @override
  void didUpdateWidget(covariant WeatherPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cityKey != widget.cityKey ||
        oldWidget.cityName != widget.cityName ||
        oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _requestId++;
      loading = false;
      error = null;
      result = null;
      cachedResult = null;
      cacheNotice = null;
      saveFailed = false;
    }
  }

  bool _matchesCity(CachedWeather cached) {
    if (cached.cityKey != widget.cityKey ||
        cached.cityName != widget.cityName) {
      return false;
    }
    final latDiff = (cached.snapshot.latitude - widget.latitude).abs();
    final lonDiff = (cached.snapshot.longitude - widget.longitude).abs();
    return latDiff <= 0.1 && lonDiff <= 0.1;
  }

  Future<void> _loadCached(int requestId, String notice) async {
    CachedWeather? cached;
    final cache = widget.cache;
    if (cache != null) {
      try {
        cached = await cache.read(widget.cityKey);
      } catch (_) {
        cached = null;
      }
    }
    if (!mounted || requestId != _requestId) return;
    setState(() {
      if (cached != null && _matchesCity(cached)) {
        cachedResult = cached;
        cacheNotice = notice;
      } else {
        cachedResult = null;
        cacheNotice = null;
        error =
            'ไม่มีข้อมูลที่บันทึกไว้ของ ${widget.cityName} '
            'จึงไม่สามารถแสดงข้อมูลเมืองนี้ได้';
      }
    });
  }

  Future<void> loadWeather() async {
    if (loading) return;
    final requestId = ++_requestId;
    setState(() {
      loading = true;
      error = null;
      result = null;
      cachedResult = null;
      cacheNotice = null;
      saveFailed = false;
    });
    try {
      final value = await (widget.api ?? WeatherApi()).fetch(
        latitude: widget.latitude,
        longitude: widget.longitude,
        apiKey: widget.apiKey,
      );
      if (!mounted || requestId != _requestId) return;
      var failedToSave = false;
      final cache = widget.cache;
      if (cache != null) {
        try {
          final fetchedAtUtc = (widget.now?.call() ?? DateTime.now()).toUtc();
          await cache.save(
            cityKey: widget.cityKey,
            cityName: widget.cityName,
            snapshot: value,
            fetchedAtUtc: fetchedAtUtc,
          );
        } catch (_) {
          failedToSave = true;
        }
        if (!mounted || requestId != _requestId) return;
      }
      setState(() {
        result = value;
        saveFailed = failedToSave;
      });
    } on TimeoutException {
      await _loadCached(requestId, 'หมดเวลารอข้อมูล');
    } on SocketException {
      await _loadCached(requestId, 'เชื่อมต่อไม่ได้');
    } on HttpException catch (e) {
      if (mounted && requestId == _requestId) {
        setState(() => error = 'บริการตอบกลับข้อผิดพลาด: ${e.message}');
      }
    } on FormatException {
      if (mounted && requestId == _requestId) {
        setState(() => error = 'ข้อมูลอากาศไม่ถูกต้อง');
      }
    } catch (_) {
      if (mounted && requestId == _requestId) {
        setState(() => error = 'ไม่สามารถดึงข้อมูลอากาศได้');
      }
    } finally {
      if (mounted && requestId == _requestId) {
        setState(() => loading = false);
      }
    }
  }

  Widget _snapshotBox({
    required Color background,
    required Color foreground,
    required IconData icon,
    required WeatherSnapshot snapshot,
  }) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: foreground, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${widget.cityName}: ${snapshot.temperature} °C · '
              '${snapshot.description}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final currentError = error;
    if (currentError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline_rounded, size: 18, color: scheme.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  currentError,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: loadWeather,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('ลองใหม่'),
          ),
        ],
      );
    }

    final snapshot = result;
    if (snapshot != null) {
      final box = _snapshotBox(
        background: successContainerColor,
        foreground: onSuccessContainerColor,
        icon: Icons.cloud_done_rounded,
        snapshot: snapshot,
      );
      if (!saveFailed) return box;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          box,
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.error_outline_rounded, size: 16, color: scheme.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'บันทึกข้อมูลลงเครื่องไม่สำเร็จ',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    final cached = cachedResult;
    if (cached != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  color: scheme.onSecondaryContainer,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${cached.cityName}: ${cached.snapshot.temperature} °C · '
                    '${cached.snapshot.description}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'ข้อมูลที่บันทึกไว้ · ดึงข้อมูลล่าสุด '
                '${thaiDateTimeLabel(cached.fetchedAtUtc)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (cacheNotice != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.cloud_off_rounded, size: 16, color: scheme.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      cacheNotice!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    if (widget.apiKey.trim().isEmpty) {
      return Row(
        children: [
          Icon(Icons.key_off_rounded, size: 18, color: scheme.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'ยังไม่ได้ตั้งค่า OWM_API_KEY สำหรับดึงข้อมูลอากาศ',
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
        ],
      );
    }

    return OutlinedButton.icon(
      onPressed: loadWeather,
      icon: const Icon(Icons.cloud_outlined),
      label: const Text('โหลดข้อมูลอากาศ'),
    );
  }
}
