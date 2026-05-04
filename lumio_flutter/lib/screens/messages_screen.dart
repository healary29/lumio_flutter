import 'package:flutter/material.dart';
import '../supabase_config.dart';
import '../theme.dart';
import '../widgets/lumio_avatar.dart';

class MessagesScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  const MessagesScreen({super.key, required this.me});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final res = await supabase.from('profiles').select('*').neq('id', widget.me['id']).order('name');
    if (mounted) setState(() {
      _users = List<Map<String, dynamic>>.from(res as List);
      _loading = false;
    });
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _searchCtrl.text.toLowerCase();
    if (q.isEmpty) return _users;
    return _users.where((u) =>
      (u['name'] as String).toLowerCase().contains(q) ||
      (u['username'] as String).toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              child: const Text('Messages', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search people…',
                  prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                  filled: true, fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.blue))
                  : _filtered.isEmpty
                      ? const Center(child: Text('No users found', style: TextStyle(color: AppColors.muted)))
                      : ListView.builder(
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) {
                            final u = _filtered[i];
                            return ListTile(
                              leading: LumioAvatar(profile: u, size: 50),
                              title: Text(u['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text('@${u['username'] ?? ''}', style: const TextStyle(color: AppColors.muted)),
                              trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
                              onTap: () => Navigator.pushNamed(context, '/chat', arguments: u),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
