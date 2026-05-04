// ─── Search Screen ─────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../supabase_config.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/lumio_avatar.dart';

class SearchScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  const SearchScreen({super.key, required this.me});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<Map<String, dynamic>> _users = [];
  List<String> _follows = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();
  String _toast = '';

  @override
  void initState() { super.initState(); _load(); }

  void _showToast(String msg) {
    setState(() => _toast = msg);
    Future.delayed(const Duration(seconds: 2), () { if (mounted) setState(() => _toast = ''); });
  }

  Future<void> _load() async {
    final u = await supabase.from('profiles').select('*').neq('id', widget.me['id']).limit(60);
    final f = await supabase.from('follows').select('following_id').eq('follower_id', widget.me['id']);
    if (mounted) setState(() {
      _users = List<Map<String, dynamic>>.from(u as List);
      _follows = (f as List).map((x) => x['following_id'] as String).toList();
      _loading = false;
    });
  }

  Future<void> _toggleFollow(Map<String, dynamic> user) async {
    final uid = user['id'] as String;
    if (_follows.contains(uid)) {
      await supabase.from('follows').delete().eq('follower_id', widget.me['id']).eq('following_id', uid);
      setState(() => _follows.remove(uid));
      _showToast('Unfollowed');
    } else {
      await supabase.from('follows').insert({'follower_id': widget.me['id'], 'following_id': uid});
      setState(() => _follows.add(uid));
      _showToast('Following ${user['name']}! 🎉');
    }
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
        child: Stack(
          children: [
            Column(
              children: [
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: const Text('Search', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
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
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(icon: const Icon(Icons.close, color: AppColors.muted), onPressed: () { _searchCtrl.clear(); setState(() {}); })
                          : null,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.blue, width: 2)),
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
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              itemCount: _filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final u = _filtered[i];
                                final isF = _follows.contains(u['id']);
                                return GestureDetector(
                                  onTap: () => Navigator.pushNamed(context, '/user_profile', arguments: u['id']),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      border: Border.all(color: AppColors.border, width: 1.5),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      children: [
                                        LumioAvatar(profile: u, size: 52),
                                        const SizedBox(width: 12),
                                        Expanded(child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(u['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                            Text('@${u['username'] ?? ''}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                                          ],
                                        )),
                                        GestureDetector(
                                          onTap: () => _toggleFollow(u),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: isF ? AppColors.bg : AppColors.accent,
                                              border: isF ? Border.all(color: AppColors.border, width: 1.5) : null,
                                              borderRadius: BorderRadius.circular(999),
                                            ),
                                            child: Text(isF ? 'Following' : 'Follow',
                                                style: TextStyle(color: isF ? AppColors.textPrimary : Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
            if (_toast.isNotEmpty)
              Positioned(
                top: 70, left: 0, right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(12)),
                    child: Text(_toast, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
