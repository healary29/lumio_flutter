import 'package:flutter/material.dart';
import '../supabase_config.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/lumio_avatar.dart';

class NotificationsScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  const NotificationsScreen({super.key, required this.me});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifs = [];
  bool _loading = true;
  String _tab = 'all';

  final _tabs = const [
    {'id': 'all', 'label': 'All'},
    {'id': 'likes', 'label': 'Likes'},
    {'id': 'comments', 'label': 'Comments'},
    {'id': 'follow', 'label': 'Follows'},
  ];

  final _icons = const {
    'like': '❤️', 'comment': '💬', 'follow': '👤',
    'video_like': '❤️', 'video_comment': '💬',
  };

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final res = await supabase.from('notifications')
        .select('*, actor:actor_id(id, name, username, avatar_url)')
        .eq('user_id', widget.me['id'])
        .order('created_at', ascending: false)
        .limit(60);
    if (mounted) setState(() {
      _notifs = List<Map<String, dynamic>>.from(res as List);
      _loading = false;
    });
    await supabase.from('notifications').update({'read': true})
        .eq('user_id', widget.me['id']).eq('read', false);
  }

  List<Map<String, dynamic>> get _filtered {
    if (_tab == 'all') return _notifs;
    if (_tab == 'likes') return _notifs.where((n) => n['type'] == 'like' || n['type'] == 'video_like').toList();
    if (_tab == 'comments') return _notifs.where((n) => n['type'] == 'comment' || n['type'] == 'video_comment').toList();
    return _notifs.where((n) => n['type'] == _tab).toList();
  }

  int get _unread => _notifs.where((n) => n['read'] == false).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.chevron_left, color: AppColors.blue, size: 28), onPressed: () => Navigator.pop(context)),
                  const Text('Notifications', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  if (_unread > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(999)),
                      child: Text('$_unread', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ],
                  const Spacer(),
                  if (_unread > 0)
                    TextButton(
                      onPressed: () async {
                        await supabase.from('notifications').update({'read': true}).eq('user_id', widget.me['id']);
                        setState(() { for (final n in _notifs) { n['read'] = true; } });
                      },
                      child: const Text('Mark all read', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            // Tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: _tabs.map((t) {
                  final active = _tab == t['id'];
                  return GestureDetector(
                    onTap: () => setState(() => _tab = t['id']!),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: active ? AppColors.blue : AppColors.bg,
                        border: Border.all(color: active ? AppColors.blue : AppColors.border, width: 1.5),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(t['label']!, style: TextStyle(
                          color: active ? Colors.white : AppColors.muted,
                          fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.blue))
                  : _filtered.isEmpty
                      ? const Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text('🔔', style: TextStyle(fontSize: 44)),
                            SizedBox(height: 12),
                            Text('No notifications yet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                            SizedBox(height: 6),
                            Text('Likes, comments and follows will appear here', style: TextStyle(color: AppColors.muted, fontSize: 13), textAlign: TextAlign.center),
                          ]),
                        )
                      : ListView.separated(
                          itemCount: _filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border2),
                          itemBuilder: (_, i) {
                            final n = _filtered[i];
                            final isUnread = n['read'] == false;
                            return Container(
                              color: isUnread ? const Color(0xFFFAFCFF) : Colors.transparent,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              child: Row(
                                children: [
                                  Text(_icons[n['type']] ?? '🔔', style: const TextStyle(fontSize: 20)),
                                  const SizedBox(width: 8),
                                  LumioAvatar(profile: n['actor'] as Map<String, dynamic>?, size: 38,
                                      onTap: () => n['actor'] != null ? Navigator.pushNamed(context, '/user_profile', arguments: n['actor']['id']) : null),
                                  const SizedBox(width: 10),
                                  Expanded(child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(n['message'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                                      const SizedBox(height: 2),
                                      Text(timeAgo(n['created_at']), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                                    ],
                                  )),
                                  if (isUnread)
                                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.blue, shape: BoxShape.circle)),
                                  IconButton(
                                    icon: const Icon(Icons.close, size: 14, color: AppColors.muted),
                                    onPressed: () async {
                                      await supabase.from('notifications').delete().eq('id', n['id']);
                                      setState(() => _notifs.remove(n));
                                    },
                                  ),
                                ],
                              ),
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
