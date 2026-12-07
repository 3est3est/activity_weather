import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/auth_gate.dart';
import 'state/activity_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  await Supabase.initialize(url: url, publishableKey: key);
  runApp(MyApp(store: ActivityStore()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.store});

  final ActivityStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Activity Weather',
      theme: buildAppTheme(),
      home: AuthGate(store: store),
    );
  }
}
