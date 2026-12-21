import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/weather_api.dart';
import '../models/weather_snapshot.dart';
import '../theme/app_theme.dart';

class WeatherPanel extends StatefulWidget {
  const WeatherPanel({
    super.key,
    required this.cityName,
    required this.latitude,
    required this.longitude,
    required this.apiKey,
    this.api,
  });

  final String cityName;
  final double latitude;
  final double longitude;
  final String apiKey;

  /// ใช้ส่ง API จำลองในเทสต์ ค่าปกติเป็น null แล้วสร้าง WeatherApi เอง
  final WeatherApi? api;

  @override
  State<WeatherPanel> createState() => _WeatherPanelState();
}

class _WeatherPanelState extends State<WeatherPanel> {
  bool loading = false;
  String? error;
  WeatherSnapshot? result;

  Future<void> loadWeather() async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
      result = null;
    });
    try {
      final value = await (widget.api ?? WeatherApi()).fetch(
        latitude: widget.latitude,
        longitude: widget.longitude,
        apiKey: widget.apiKey,
      );
      if (!mounted) return;
      setState(() {
        result = value;
      });
    } on TimeoutException {
      if (mounted) setState(() => error = 'หมดเวลารอข้อมูล');
    } on SocketException {
      if (mounted) setState(() => error = 'เชื่อมต่อเครือข่ายไม่ได้');
    } on HttpException catch (e) {
      if (mounted) {
        setState(() => error = 'บริการตอบกลับข้อผิดพลาด: ${e.message}');
      }
    } on FormatException {
      if (mounted) setState(() => error = 'ข้อมูลอากาศไม่ถูกต้อง');
    } catch (_) {
      if (mounted) setState(() => error = 'ไม่สามารถดึงข้อมูลอากาศได้');
    } finally {
      if (mounted) setState(() => loading = false);
    }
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
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: successContainerColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cloud_done_rounded,
              color: onSuccessContainerColor,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${widget.cityName}: ${snapshot.temperature} °C · '
                '${snapshot.description}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: onSuccessContainerColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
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
