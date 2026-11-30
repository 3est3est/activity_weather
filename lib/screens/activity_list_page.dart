import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../state/activity_store.dart';
import 'activity_detail_page.dart';
import 'activity_form_page.dart';

class ActivityListPage extends StatefulWidget {
  const ActivityListPage({super.key, required this.store});

  final ActivityStore store;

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

    widget.store.add(result['title']!, result['date']!, result['detail']!);
  }

  Future<void> _editActivity(Activity activity) async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute<Map<String, String>>(
        builder: (context) => ActivityFormPage(initial: activity),
      ),
    );

    if (result == null) return;

    widget.store.updateById(
      activity.id,
      result['title']!,
      result['date']!,
      result['detail']!,
    );
  }

  void _deleteActivity(Activity activity) {
    widget.store.removeById(activity.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('กิจกรรม')),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, child) {
          final items = widget.store.items;

          if (items.isEmpty) {
            return const Center(child: Text('ยังไม่มีรายการ'));
          }

          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(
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
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _editActivity(item);
                    } else if (value == 'delete') {
                      _deleteActivity(item);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem<String>(value: 'edit', child: Text('แก้ไข')),
                    PopupMenuItem<String>(value: 'delete', child: Text('ลบ')),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        tooltip: 'เพิ่มกิจกรรม',
        icon: const Icon(Icons.add),
        label: const Text('เพิ่มกิจกรรม'),
      ),
    );
  }
}
