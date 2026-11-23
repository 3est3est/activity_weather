import 'package:flutter/material.dart';

class ActivityDetailPage extends StatelessWidget {
  const ActivityDetailPage({
    super.key,
    required this.title,
    required this.date,
    required this.detail,
  });

  final String title;
  final String date;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)), // ปุ่ม Back โผล่อัตโนมัติ
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(date),
            const SizedBox(height: 16),
            Text(detail),
          ],
        ),
      ),
    );
  }
}
