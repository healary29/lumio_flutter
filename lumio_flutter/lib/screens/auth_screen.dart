import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_config.dart';
import '../theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  bool _loading = false;
  bool _showPw = false;
  bool _showConfirm = false;

  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  String _err = '';
  String _ok = '';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  int get _pwStrength {
    final pw = _pwCtrl.text;
    int s = 0;
    if (pw.length >= 8) s++;
    if (pw.contains(RegExp(r'[A-Z]'))) s++;
    if (pw.contains(RegExp(r'[a-z]'))) s++;
    if (pw.contains(RegExp(r'[0-9]'))) s++;
    return s;
  }

  Color get _pwColor {
    final s = _pwStrength;
    if (s <= 1) return AppColors.red;
    if (s <= 2) return AppColors.orange;
    if (s <= 3) return AppColors.blue;
    return AppColors.green;
  }

  String get _pwLabel {
    final s = _pwStrength;
    if (s <= 1) return 'Weak';
    if (s <= 2) return 'Fair';
    if (s <= 3) return 'Good';
    return 'Strong';
  }

  String? _validate() {
    if (_nameCtrl.text.trim().length < 2) return 'Name must be at least 2 characters.';
    if (_usernameCtrl.text.trim().length < 3) return 'Username must be at least 3 characters.';
    if (_usernameCtrl.text.contains(' ')) return 'Username cannot contain spaces.';
    if (!RegExp(r'^[a-zA-Z0-9._]+$').hasMatch(_usernameCtrl.text)) {
      return 'Only letters, numbers, dots and underscores.';
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_emailCtrl.text)) {
      return 'Enter a valid email address.';
    }
    if (_pwCtrl.text.length < 8) return 'Password must be at least 8 characters.';
    if (!_pwCtrl.text.contains(RegExp(r'[A-Z]'))) return 'Password needs an uppercase letter.';
    if (!_pwCtrl.text.contains(RegExp(r'[0-9]'))) return 'Password needs a number.';
    if (_pwCtrl.text != _confirmCtrl.text) return 'Passwords do not match.';
    return null;
  }

  Future<void> _login() async {
    setState(() { _err = ''; _ok = ''; _loading = true; });
    try {
      await supabase.auth.signInWithPassword(
        email: _emailCtrl.text.trim(),
        password: _pwCtrl.text,
      );
    } on AuthException catch (e) {
      setState(() => _err = e.message.contains('Invalid') ? 'Incorrect email or password.' : e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signup() async {
    setState(() { _err = ''; _ok = ''; });
    final valErr = _validate();
    if (valErr != null) { setState(() => _err = valErr); return; }
    setState(() => _loading = true);
    try {
      await supabase.auth.signUp(
        email: _emailCtrl.text.trim(),
        password: _pwCtrl.text,
        data: {
          'name': _nameCtrl.text.trim(),
          'username': _usernameCtrl.text.toLowerCase().trim(),
        },
      );
      setState(() => _ok = '✅ Account created! Check your email, then log in.');
    } on AuthException catch (e) {
      setState(() => _err = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 32),
              const Text('Lumio',
                  style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      color: AppColors.blue,
                      letterSpacing: -1)),
              const SizedBox(height: 6),
              const Text('Connect. Share. Discover.',
                  style: TextStyle(color: AppColors.muted, fontSize: 14)),
              const SizedBox(height: 32),

              // Tab switcher
              Container(
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: ['Log In', 'Sign Up'].asMap().entries.map((e) {
                    final active = (_isLogin && e.key == 0) || (!_isLogin && e.key == 1);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _isLogin = e.key == 0;
                          _err = '';
                          _ok = '';
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: active ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: active
                                ? [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4, offset: const Offset(0, 2))]
                                : [],
                          ),
                          alignment: Alignment.center,
                          child: Text(e.value,
                              style: TextStyle(
                                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                                color: active ? AppColors.textPrimary : AppColors.muted,
                              )),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),

              if (!_isLogin) ...[
                _fieldLabel('Full Name'),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(hintText: 'Your full name'),
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                _fieldLabel('Username'),
                TextField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(hintText: 'letters, numbers, . and _'),
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
              ],

              _fieldLabel('Email'),
              TextField(
                controller: _emailCtrl,
                decoration: const InputDecoration(hintText: 'your@email.com'),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),

              _fieldLabel('Password'),
              TextField(
                controller: _pwCtrl,
                obscureText: !_showPw,
                decoration: InputDecoration(
                  hintText: _isLogin ? '••••••••' : 'Min 8 chars, A-Z, 0-9…',
                  suffixIcon: IconButton(
                    icon: Icon(_showPw ? Icons.visibility_off : Icons.visibility, color: AppColors.muted),
                    onPressed: () => setState(() => _showPw = !_showPw),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),

              if (!_isLogin && _pwCtrl.text.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: List.generate(4, (i) => Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: i < _pwStrength ? _pwColor : AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  )),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(_pwLabel,
                      style: TextStyle(color: _pwColor, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],

              if (!_isLogin) ...[
                const SizedBox(height: 14),
                _fieldLabel('Confirm Password'),
                TextField(
                  controller: _confirmCtrl,
                  obscureText: !_showConfirm,
                  decoration: InputDecoration(
                    hintText: 'Re-enter your password',
                    suffixIcon: IconButton(
                      icon: Icon(_showConfirm ? Icons.visibility_off : Icons.visibility, color: AppColors.muted),
                      onPressed: () => setState(() => _showConfirm = !_showConfirm),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: _confirmCtrl.text.isEmpty
                            ? AppColors.blue
                            : _confirmCtrl.text == _pwCtrl.text
                                ? AppColors.green
                                : AppColors.red,
                        width: 2,
                      ),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (_confirmCtrl.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _confirmCtrl.text == _pwCtrl.text ? '✓ Passwords match' : 'Passwords do not match',
                        style: TextStyle(
                          color: _confirmCtrl.text == _pwCtrl.text ? AppColors.green : AppColors.red,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
              ],

              if (_err.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: AppColors.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(_err,
                      style: const TextStyle(color: AppColors.red, fontSize: 13),
                      textAlign: TextAlign.center),
                ),
              ],
              if (_ok.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: AppColors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(_ok,
                      style: const TextStyle(color: AppColors.green, fontSize: 13),
                      textAlign: TextAlign.center),
                ),
              ],

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : (_isLogin ? _login : _signup),
                  child: _loading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(_isLogin ? 'Log In' : 'Create Account'),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(label.toUpperCase(),
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                  letterSpacing: 0.5)),
        ),
      );
}
