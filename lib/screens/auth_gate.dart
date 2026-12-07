import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/profile_repository.dart';
import '../state/activity_store.dart';
import '../state/auth_actions.dart';
import '../widgets/result_snack_bar.dart';
import 'activity_list_page.dart';
import 'auth_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.store});

  final ActivityStore store;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final SupabaseClient _client = Supabase.instance.client;
  late final AuthActions _actions = AuthActions(_client);
  late final ProfileRepository _profileRepository = ProfileRepository(_client);
  late final StreamSubscription<AuthState> _subscription;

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
        _showAuthMessage('เข้าสู่ระบบสำเร็จ');
      } else if (state.event == AuthChangeEvent.signedOut) {
        _showAuthMessage('ออกจากระบบแล้ว');
      }
    });
  }

  /// แสดงข้อความสั้น ๆ ให้เห็นชัดว่ากำลังอยู่สถานะไหน เหมาะกับตอนแคปหลักฐาน
  void _showAuthMessage(String message) {
    showResultSnackBar(
      context,
      success: true,
      title: message,
      duration: const Duration(seconds: 6),
    );
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  Future<void> _signOut() async {
    await _actions.signOut();
    widget.store.clear();
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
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

    if (_user == null) {
      return AuthPage(actions: _actions);
    }

    return ActivityListPage(
      store: widget.store,
      onSignOut: _signOut,
      profileRepository: _profileRepository,
    );
  }
}
