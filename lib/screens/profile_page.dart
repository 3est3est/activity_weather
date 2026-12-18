import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/profile_repository.dart';
import '../widgets/result_snack_bar.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.repository});

  final ProfileRepository repository;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cityController = TextEditingController();

  StreamSubscription<AuthState>? _authSubscription;

  bool _loading = true;
  bool _saving = false;
  bool _hasProfile = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _authSubscription = widget.repository.client.auth.onAuthStateChange.listen((
      state,
    ) {
      if (!mounted) return;
      if (state.event == AuthChangeEvent.signedOut) {
        _backToSignIn();
      }
    });
    _fetchProfile();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _nameController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  bool get _signedIn => widget.repository.client.auth.currentUser != null;

  bool _leaving = false;

  void _backToSignIn() {
    if (_leaving || !mounted) return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).maybePop();
    });
  }

  Future<void> _load() async {
    if (!_signedIn) {
      _backToSignIn();
      return;
    }

    setState(() {
      _loading = true;
      _loadError = null;
    });

    await _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    if (!_signedIn) {
      _backToSignIn();
      return;
    }

    try {
      final profile = await widget.repository.readProfile();
      if (!mounted) return;

      setState(() {
        _hasProfile = profile != null;
        _nameController.text = (profile?['display_name'] as String?) ?? '';
        _cityController.text = (profile?['preferred_city'] as String?) ?? '';
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'โหลดข้อมูลไม่สำเร็จ';
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_signedIn) {
      _backToSignIn();
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final name = _nameController.text.trim();
    final city = _cityController.text.trim();

    try {
      await widget.repository.saveProfile(
        name: name,
        city: city.isEmpty ? null : city,
      );

      Map<String, dynamic>? saved;
      try {
        saved = await widget.repository.readProfile();
      } catch (_) {
        saved = null;
      }
      if (!mounted) return;

      setState(() {
        _hasProfile = true;
        _nameController.text =
            (saved?['display_name'] as String?) ?? _nameController.text.trim();
        _cityController.text =
            (saved?['preferred_city'] as String?) ??
            _cityController.text.trim();
      });

      showResultSnackBar(
        context,
        success: true,
        title: 'บันทึกโปรไฟล์สำเร็จ',
        subtitle: 'ข้อมูลถูกบันทึกแล้ว',
      );
    } on StateError {
      _backToSignIn();
    } catch (_) {
      if (!mounted) return;
      showResultSnackBar(
        context,
        success: false,
        title: 'บันทึกไม่สำเร็จ',
        subtitle: 'ลองอีกครั้งได้เลย',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('โปรไฟล์')),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('กำลังโหลด...'),
          ],
        ),
      );
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 56,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(_loadError!, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 24),
              FilledButton(onPressed: _load, child: const Text('ลองใหม่')),
            ],
          ),
        ),
      );
    }

    return _buildForm();
  }

  Widget _buildForm() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  Icons.person_rounded,
                  size: 32,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  _hasProfile ? 'ข้อมูลส่วนตัว' : 'สร้างโปรไฟล์ของคุณ',
                  style: theme.textTheme.headlineSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (!_hasProfile) ...[
            Card(
              color: scheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'ยังไม่มีข้อมูลโปรไฟล์ กรอกชื่อที่แสดงแล้วกดบันทึกเพื่อสร้างข้อมูลของคุณ',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
          TextFormField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'ชื่อที่แสดง',
              hintText: 'เช่น Mali',
            ),
            validator: (value) {
              final name = (value ?? '').trim();
              if (name.isEmpty) return 'กรุณาใส่ชื่อที่แสดง';
              if (name.length > 60) return 'ชื่อต้องไม่เกิน 60 ตัวอักษร';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _cityController,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _save(),
            decoration: const InputDecoration(
              labelText: 'เมืองที่ชอบ (ไม่บังคับ)',
              hintText: 'เช่น Bangkok',
            ),
            validator: (value) {
              final city = (value ?? '').trim();
              if (city.length > 60) return 'ชื่อเมืองต้องไม่เกิน 60 ตัวอักษร';
              return null;
            },
          ),
          if (_saving) ...[
            const SizedBox(height: 20),
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
            Text('กำลังบันทึก...', style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'กำลังบันทึก...' : 'บันทึก'),
          ),
        ],
      ),
    );
  }
}
