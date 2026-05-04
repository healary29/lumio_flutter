import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../supabase_config.dart';
import '../theme.dart';
import '../widgets/lumio_avatar.dart';

class SettingsScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  final void Function(Map<String, dynamic>) onProfileUpdated;
  const SettingsScreen({super.key, required this.me, required this.onProfileUpdated});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _nameCtrl = TextEditingController(text: widget.me['name'] ?? '');
  late final _usernameCtrl = TextEditingController(text: widget.me['username'] ?? '');
  late final _bioCtrl = TextEditingController(text: widget.me['bio'] ?? '');
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();
  bool _saving = false;
  bool _pwSaving = false;
  bool _avatarLoading = false;
  String _toast = '';
  bool _toastErr = false;
  late Map<String, dynamic> _localProfile = Map.from(widget.me);

  void _showToast(String msg, {bool err = false}) {
    setState(() { _toast = msg; _toastErr = err; });
    Future.delayed(const Duration(seconds: 2), () { if (mounted) setState(() => _toast = ''); });
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) return _showToast('Name cannot be empty.', err: true);
    if (_usernameCtrl.text.trim().isEmpty) return _showToast('Username cannot be empty.', err: true);
    setState(() => _saving = true);
    await supabase.from('profiles').update({
      'name': _nameCtrl.text.trim(),
      'username': _usernameCtrl.text.toLowerCase().trim(),
      'bio': _bioCtrl.text.trim(),
    }).eq('id', widget.me['id']);
    _localProfile = {..._localProfile, 'name': _nameCtrl.text.trim(), 'username': _usernameCtrl.text.toLowerCase().trim(), 'bio': _bioCtrl.text.trim()};
    widget.onProfileUpdated(_localProfile);
    _showToast('Profile updated! ✓');
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _changePassword() async {
    if (_newPwCtrl.text.length < 8) return _showToast('Password must be at least 8 characters.', err: true);
    if (_newPwCtrl.text != _confirmPwCtrl.text) return _showToast('Passwords do not match.', err: true);
    setState(() => _pwSaving = true);
    await supabase.auth.updateUser(UserAttributes(password: _newPwCtrl.text));
    _newPwCtrl.clear(); _confirmPwCtrl.clear();
    _showToast('Password changed! ✓');
    if (mounted) setState(() => _pwSaving = false);
  }

  Future<void> _pickAvatar() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (file == null) return;
    setState(() => _avatarLoading = true);
    final bytes = await file.readAsBytes();
    final ext = file.name.split('.').last;
    final path = 'avatars/${widget.me['id']}.$ext';
    await supabase.storage.from('avatars').uploadBinary(path, bytes, fileOptions: FileOptions(upsert: true, contentType: 'image/$ext'));
    final url = supabase.storage.from('avatars').getPublicUrl(path);
    await supabase.from('profiles').update({'avatar_url': url}).eq('id', widget.me['id']);
    _localProfile = {..._localProfile, 'avatar_url': url};
    widget.onProfileUpdated(_localProfile);
    _showToast('Avatar updated! ✓');
    if (mounted) setState(() => _avatarLoading = false);
  }

  void _logout() {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Log Out'),
      content: const Text('Are you sure you want to log out?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        TextButton(onPressed: () { Navigator.pop(ctx); supabase.auth.signOut(); }, child: const Text('Log Out', style: TextStyle(color: AppColors.red))),
      ],
    ));
  }

  void _deleteAccount() {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete Account'),
      content: const Text('This will permanently delete all your data. This cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        TextButton(
          onPressed: () async {
            Navigator.pop(ctx);
            await supabase.from('profiles').delete().eq('id', widget.me['id']);
            await supabase.auth.signOut();
          },
          child: const Text('Delete', style: TextStyle(color: AppColors.red)),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Stack(children: [
          Column(children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(children: [
                IconButton(icon: const Icon(Icons.chevron_left, color: AppColors.blue, size: 28), onPressed: () => Navigator.pop(context)),
                const Text('Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ]),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  // Avatar
                  _Section(title: 'PROFILE PICTURE', child: Row(children: [
                    LumioAvatar(profile: _localProfile, size: 72),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: _avatarLoading ? null : _pickAvatar,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                        decoration: BoxDecoration(border: Border.all(color: AppColors.blue, width: 1.5), borderRadius: BorderRadius.circular(999)),
                        child: _avatarLoading
                            ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.blue))
                            : const Row(children: [
                                Icon(Icons.camera_alt_outlined, color: AppColors.blue, size: 18),
                                SizedBox(width: 6),
                                Text('Change Photo', style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700, fontSize: 13)),
                              ]),
                      ),
                    ),
                  ])),
                  const SizedBox(height: 16),
                  // Profile info
                  _Section(title: 'PROFILE INFO', child: Column(children: [
                    _Field(label: 'Full Name', child: TextField(controller: _nameCtrl, decoration: const InputDecoration(hintText: 'Your full name'), textCapitalization: TextCapitalization.words)),
                    const SizedBox(height: 14),
                    _Field(label: 'Username', child: TextField(controller: _usernameCtrl, decoration: const InputDecoration(hintText: 'username'), autocorrect: false)),
                    const SizedBox(height: 14),
                    _Field(label: 'Bio', child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      TextField(controller: _bioCtrl, maxLines: 3, maxLength: 160, decoration: const InputDecoration(hintText: 'Tell people about yourself…', counterText: '')),
                      const SizedBox(height: 4),
                      Text('${_bioCtrl.text.length}/160', style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                    ])),
                    const SizedBox(height: 16),
                    SizedBox(width: double.infinity, child: ElevatedButton(
                      onPressed: _saving ? null : _saveProfile,
                      child: _saving ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Save Changes'),
                    )),
                  ])),
                  const SizedBox(height: 16),
                  // Change password
                  _Section(title: 'CHANGE PASSWORD', child: Column(children: [
                    _Field(label: 'New Password', child: TextField(controller: _newPwCtrl, obscureText: true, decoration: const InputDecoration(hintText: 'Min 8 characters'))),
                    const SizedBox(height: 14),
                    _Field(label: 'Confirm Password', child: TextField(controller: _confirmPwCtrl, obscureText: true, decoration: const InputDecoration(hintText: 'Re-enter password'))),
                    const SizedBox(height: 16),
                    SizedBox(width: double.infinity, child: OutlinedButton(
                      onPressed: _pwSaving ? null : _changePassword,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.border, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _pwSaving ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Update Password', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
                    )),
                  ])),
                  const SizedBox(height: 16),
                  // Account
                  _Section(title: 'ACCOUNT', child: Column(children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.logout, color: AppColors.red),
                      title: const Text('Log Out', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w600)),
                      onTap: _logout,
                    ),
                    const Divider(height: 1, color: AppColors.border2),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.delete_outline, color: AppColors.red),
                      title: const Text('Delete Account', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w600)),
                      onTap: _deleteAccount,
                    ),
                  ])),
                  const SizedBox(height: 40),
                ]),
              ),
            ),
          ]),
          if (_toast.isNotEmpty)
            Positioned(
              top: 70, left: 0, right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(color: _toastErr ? AppColors.red : AppColors.accent, borderRadius: BorderRadius.circular(12)),
                  child: Text(_toast, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.surface, border: Border.all(color: AppColors.border, width: 1.5), borderRadius: BorderRadius.circular(16)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted, letterSpacing: 1)),
      const SizedBox(height: 16),
      child,
    ]),
  );
}

class _Field extends StatelessWidget {
  final String label;
  final Widget child;
  const _Field({required this.label, required this.child});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.muted, letterSpacing: 0.5)),
    const SizedBox(height: 6),
    child,
  ]);
}
