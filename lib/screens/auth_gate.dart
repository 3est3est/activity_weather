import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/activity_database.dart';
import '../data/profile_repository.dart';
import '../data/weather_cache_repository.dart';
import '../state/activity_store.dart';
import '../state/auth_actions.dart';
import '../widgets/result_snack_bar.dart';
import 'activity_list_page.dart';
import 'auth_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final SupabaseClient _client = Supabase.instance.client;
  late final AuthActions _actions = AuthActions(_client);
  late final ProfileRepository _profileRepository = ProfileRepository(_client);
  late final StreamSubscription<AuthState> _subscription;
  late final Future<Database> _database = openActivityDatabase();

  ActivityStore? _store;
  WeatherCacheRepository? _weatherCacheRepository;
  String? _storeUserId;
  bool _restoring = true;
  User? _user;

  @override
  void initState() {
    super.initState();
    _user = _client.auth.currentUser;

    _subscription = _client.auth.onAuthStateChange.listen((state) {
      if (!mounted) return;
      final wasSignedIn = _user != null;
      setState(() {
        _user = state.session?.user;
        _restoring = false;
      });

      final isSignedIn = _user != null;
      if (state.event == AuthChangeEvent.signedIn &&
          !wasSignedIn &&
          isSignedIn) {
        _announceSignIn(_user);
      } else if (state.event == AuthChangeEvent.signedOut) {
        _showAuthMessage('ออกจากระบบแล้ว');
      }

      _syncStore(_user);
    });

    if (_user != null) _syncStore(_user);
  }

  /// สร้าง store ที่ผูกกับฐานข้อมูลและเจ้าของบัญชีคนปัจจุบัน
  Future<void> _syncStore(User? user) async {
    if (user == null) {
      _storeUserId = null;
      if (_store != null && mounted) {
        setState(() {
          _store = null;
          _weatherCacheRepository = null;
        });
      }
      return;
    }

    if (_storeUserId == user.id) return;
    _storeUserId = user.id;

    final db = await _database;
    if (!mounted) return;
    if (_client.auth.currentUser?.id != user.id) return;

    final store = ActivityStore(database: db, userId: user.id);
    final weatherCache = WeatherCacheRepository(db);
    setState(() {
      _store = store;
      _weatherCacheRepository = weatherCache;
    });
    await store.load();
  }

  /// อ่านชื่อที่แสดงของบัญชีที่เพิ่งเข้าสู่ระบบ แล้วค่อยแจ้งผล
  Future<void> _announceSignIn(User? user) async {
    String? name;
    try {
      final profile = await _profileRepository.readProfile();
      name = profile?['display_name'] as String?;
    } catch (_) {
      // อ่านโปรไฟล์ไม่ได้ก็ใช้ชื่อสำรอง
    }

    if (!mounted || _user?.id != user?.id) return;

    final displayName = (name == null || name.trim().isEmpty)
        ? 'บัญชีของฉัน'
        : name.trim();
    _showAuthMessage('เข้าสู่ระบบสำเร็จ · $displayName');
  }

  /// แสดงข้อความสั้น ๆ ให้เห็นชัดว่ากำลังอยู่สถานะไหน เหมาะกับตอนแคปหลักฐาน
  void _showAuthMessage(String message) {
    showResultSnackBar(
      context,
      success: true,
      title: message,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    _subscription.cancel();
    _store?.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    await _actions.signOut();
    if (!mounted) return;
    setState(() {
      _store = null;
      _weatherCacheRepository = null;
      _storeUserId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring || (_user != null && _store == null)) {
      return const _StartupPage();
    }

    if (_user == null) {
      return AuthPage(actions: _actions);
    }

    return ActivityListPage(
      store: _store!,
      onSignOut: _signOut,
      profileRepository: _profileRepository,
      weatherCacheRepository: _weatherCacheRepository,
    );
  }
}

class _StartupPage extends StatelessWidget {
  const _StartupPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.wb_sunny_rounded,
                size: 36,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 16),
            const Text('กำลังโหลด...'),
          ],
        ),
      ),
    );
  }
}
