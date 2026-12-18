import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/auth_actions.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.actions});

  final AuthActions actions;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

enum _AuthMode { signIn, signUp }

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  _AuthMode? _busyMode;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit(_AuthMode mode) async {
    if (_busyMode != null) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _busyMode = mode;
      _error = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      if (mode == _AuthMode.signUp) {
        final response = await widget.actions.signUp(email, password);
        if (!mounted) return;
        if (response.session == null) {
          setState(() => _error = 'สมัครแล้ว กรุณายืนยันอีเมลก่อนเข้าสู่ระบบ');
        }
      } else {
        await widget.actions.signIn(email, password);
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _error = _thaiMessage(error));
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'เชื่อมต่อไม่สำเร็จ ลองใหม่อีกครั้ง');
    } finally {
      if (mounted) setState(() => _busyMode = null);
    }
  }

  String _thaiMessage(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';
    }
    if (message.contains('already registered')) {
      return 'อีเมลนี้ถูกใช้แล้ว';
    }
    if (message.contains('password should be at least')) {
      return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
    }
    if (message.contains('email not confirmed')) {
      return 'ยังไม่ได้ยืนยันอีเมล กรุณาตรวจกล่องจดหมาย';
    }
    if (message.contains('rate limit')) {
      return 'ลองบ่อยเกินไป รอสักครู่แล้วลองใหม่';
    }
    return error.message;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final busy = _busyMode != null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
                children: [
                  Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Icon(
                        Icons.wb_sunny_rounded,
                        size: 44,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Activity Weather',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall?.copyWith(height: 1.15),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'เข้าสู่ระบบเพื่อจัดการกิจกรรมของคุณ',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'อีเมล',
                      hintText: 'you@example.com',
                    ),
                    validator: (value) {
                      final email = (value ?? '').trim();
                      if (email.isEmpty) return 'กรุณาใส่อีเมล';
                      if (!email.contains('@') || !email.contains('.')) {
                        return 'อีเมลไม่ถูกต้อง';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(_AuthMode.signIn),
                    decoration: const InputDecoration(labelText: 'รหัสผ่าน'),
                    validator: (value) {
                      final password = value ?? '';
                      if (password.isEmpty) return 'กรุณาใส่รหัสผ่าน';
                      if (password.length < 6) {
                        return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
                      }
                      return null;
                    },
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: scheme.onErrorContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _error!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (busy) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 16),
                  ],
                  FilledButton(
                    onPressed: busy ? null : () => _submit(_AuthMode.signIn),
                    child: Text(
                      _busyMode == _AuthMode.signIn
                          ? 'กำลังเข้าสู่ระบบ...'
                          : 'เข้าสู่ระบบ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: busy ? null : () => _submit(_AuthMode.signUp),
                    child: Text(
                      _busyMode == _AuthMode.signUp
                          ? 'กำลังสมัคร...'
                          : 'สมัครสมาชิก',
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
