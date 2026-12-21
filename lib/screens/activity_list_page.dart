import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/profile_repository.dart';
import '../data/weather_cache_repository.dart';
import '../models/activity.dart';
import '../state/activity_store.dart';
import '../widgets/result_snack_bar.dart';
import 'activity_detail_page.dart';
import 'activity_form_page.dart';
import 'city_catalog_page.dart';
import 'profile_page.dart';

class ActivityListPage extends StatefulWidget {
  const ActivityListPage({
    super.key,
    required this.store,
    required this.onSignOut,
    this.profileRepository,
    this.weatherCacheRepository,
  });

  final ActivityStore store;
  final Future<void> Function() onSignOut;
  final ProfileRepository? profileRepository;
  final WeatherCacheRepository? weatherCacheRepository;

  @override
  State<ActivityListPage> createState() => _ActivityListPageState();
}

class _ActivityListPageState extends State<ActivityListPage> {
  Future<void> _openForm() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute<Map<String, String>>(
        builder: (context) => const ActivityFormPage(),
      ),
    );

    if (result == null) return; // กด Back ก่อนบันทึก → ไม่ต้องเพิ่ม

    try {
      await widget.store.add(
        result['title']!,
        result['date']!,
        result['detail']!,
      );
    } catch (_) {
      if (!mounted) return;
      showResultSnackBar(
        context,
        success: false,
        title: 'บันทึกไม่สำเร็จ',
        subtitle: 'ลองใหม่อีกครั้ง',
      );
    }
  }

  Future<void> _editActivity(Activity activity) async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute<Map<String, String>>(
        builder: (context) => ActivityFormPage(initial: activity),
      ),
    );

    if (result == null) return;

    try {
      await widget.store.updateById(
        activity.id,
        result['title']!,
        result['date']!,
        result['detail']!,
      );
    } catch (_) {
      if (!mounted) return;
      showResultSnackBar(
        context,
        success: false,
        title: 'บันทึกไม่สำเร็จ',
        subtitle: 'ลองใหม่อีกครั้ง',
      );
    }
  }

  Future<void> _deleteActivity(Activity activity) async {
    try {
      await widget.store.removeById(activity.id);
    } catch (_) {
      if (!mounted) return;
      showResultSnackBar(
        context,
        success: false,
        title: 'ลบไม่สำเร็จ',
        subtitle: 'ลองใหม่อีกครั้ง',
      );
    }
  }

  void _openProfile() {
    final repository =
        widget.profileRepository ?? ProfileRepository(Supabase.instance.client);

    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => ProfilePage(repository: repository),
      ),
    );
  }

  void _openCityCatalog() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) =>
            CityCatalogPage(weatherCache: widget.weatherCacheRepository),
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await widget.onSignOut();
    } catch (_) {
      if (!mounted) return;
      showResultSnackBar(
        context,
        success: false,
        title: 'ออกจากระบบไม่สำเร็จ',
        subtitle: 'ลองใหม่อีกครั้ง',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('กิจกรรม'),
        actions: [
          IconButton.filledTonal(
            tooltip: 'แคตตาล็อกเมือง',
            icon: const Icon(Icons.location_city_rounded),
            onPressed: _openCityCatalog,
          ),
          const SizedBox(width: 4),
          IconButton.filledTonal(
            tooltip: 'โปรไฟล์',
            icon: const Icon(Icons.person_rounded),
            onPressed: _openProfile,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8, left: 4),
            child: IconButton.filledTonal(
              tooltip: 'ออกจากระบบ',
              icon: const Icon(Icons.logout_rounded),
              onPressed: _signOut,
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, child) {
          final items = widget.store.items;

          if (items.isEmpty) {
            return const _EmptyState();
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: ListTile(
                  title: Text(item.title),
                  subtitle: Text(item.date),
                  onTap: () {
                    Navigator.push<void>(
                      context,
                      MaterialPageRoute<void>(
                        builder: (context) => ActivityDetailPage(
                          title: item.title,
                          date: item.date,
                          detail: item.detail,
                        ),
                      ),
                    );
                  },
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'แก้ไข',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.edit_rounded),
                        onPressed: () => _editActivity(item),
                      ),
                      IconButton(
                        tooltip: 'ลบ',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        onPressed: () => _deleteActivity(item),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        tooltip: 'เพิ่มกิจกรรม',
        icon: const Icon(Icons.add_rounded),
        label: const Text('เพิ่มกิจกรรม'),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(32),
              ),
              child: Icon(
                Icons.event_note_rounded,
                size: 44,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'ยังไม่มีรายการ',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'กดปุ่มด้านล่างเพื่อเพิ่มกิจกรรมแรก',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
