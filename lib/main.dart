import 'package:flutter/material.dart';

import 'screens/activity_list_page.dart';
import 'state/activity_store.dart';

void main() {
  runApp(MyApp(store: ActivityStore()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.store});

  final ActivityStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Activity Weather',
      home: ActivityListPage(store: store),
    );
  }
}
