import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import '../supabase_config.dart';
import '../theme.dart';
import '../widgets/lumio_avatar.dart';

class ProfileScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  final String? userId; // null = own profile
  const ProfileScreen({super.key, required this.me, this.userId});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  List _posts = [], _videos = [];
  int _followers = 0, _following = 0;
  bool _isFollowing = false;
  bool _loading = true;
  String _tab = 'posts';
  String _toast = '';

  String get _uid => widget.userId ?? widget.me['id'];
  bool get _isOwn => _uid == widget.me['id'];

  @override
  void initState() { super.initState(); _load(); }

  void _showToast(String msg) {
    setState(() => _toast = msg);
    Future.delayed(const Duration(seconds: 2), () { if (mounted) setState(() => _toast = ''); });
  }

  Future<void> _load() async {
    final p = await supabase.from('profiles').select('*').eq('id', _uid).single();
    final ps = await supabase.from('posts').select('*, likes(user_id), comments(id)').eq('user_id', _uid).order('created_at', ascending: false);
    final vs = await supabase.from('videos').select('*, video_likes(user_id), video_comments(id)').eq('user_id', _uid).order('created_at', ascending: false);
    final fcRes = await supabase.from('follows').select('*', const FetchOptions(count: CountOption.exact, head: true)).eq('following_id', _uid);
    final fgRes = await supabase.from('follows').select('*', const FetchOptions(count: CountOption.exact, head: true)).eq('follower_id', _uid);
    final fck = await supabase.from('follows').select('id').eq('follower_id', widget.me['id']).eq('following_id', _uid);
    if (mounted) setState(() {
      _profile = p as Map<String, dynamic>;
      _posts = ps as List;
      _videos = vs as List;
      _followers = fcRes.count ?? 0;
      _following = fgRes.count ?? 0;
      _isFollowing = (fck as List).isNotEmpty;
      _loading = false;
    });
  }

  Future<void> _toggleFollow() async {
    if (_isFollowing) {
      await supabase.from('follows').delete().eq('follower_id', widget.me['id']).eq('following_id', _uid);
      setState(() { _isFollowing = false; _followers--; });
      _showToast('Unfollowed');
    } else {
      await supabase.from('follows').insert({'follower_id': widget.me['id'], 'following_id': _uid});
      setState(() { _isFollowing = true; _followers++; });
      _showToast('Following ${_profile?['name']}! 🎉');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.blue)));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Stack(children: [
          CustomScrollView(
            slivers: [
              // App bar
              SliverToBoxAdapter(child: Container(
                color: AppColors.surface,
                child: Column(children: [
                  if (!_isOwn)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      child: Row(children: [
                        IconButton(icon: const Icon(Icons.chevron_left, color: AppColors.blue, size: 28), onPressed: () => Navigator.pop(context)),
                        Expanded(child: Text(_profile?['name'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                      ]),
                    ),
                  // Cover
                  Container(height: 120, color: AppColors.blueLight),
                  // Profile card
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(
                        children: [
                          Transform.translate(
                            offset: const Offset(0, -30),
                            child: Container(
                              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.surface, width: 4)),
                              child: LumioAvatar(profile: _profile, size: 80),
                            ),
                          ),
                          const Spacer(),
                          if (_isOwn)
                            OutlinedButton(
                              onPressed: () => Navigator.pushNamed(context, '/settings').then((_) => _load()),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.border, width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                              ),
                              child: const Text('Edit Profile', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
                            )
                          else
                            Row(children: [
                              GestureDetector(
                                onTap: _toggleFollow,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: _isFollowing ? AppColors.bg : AppColors.blue,
                                    border: _isFollowing ? Border.all(color: AppColors.border, width: 1.5) : null,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(_isFollowing ? 'Following' : 'Follow',
                                      style: TextStyle(color: _isFollowing ? AppColors.textPrimary : Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => Navigator.pushNamed(context, '/chat', arguments: _profile),
                                child: Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(border: Border.all(color: AppColors.border, width: 1.5), borderRadius: BorderRadius.circular(999)),
                                  child: const Icon(Icons.chat_bubble_outline, size: 18),
                                ),
                              ),
                            ]),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(_profile?['name'] ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('@${_profile?['username'] ?? ''}', style: const TextStyle(color: AppColors.muted, fontSize: 14)),
                      if ((_profile?['bio'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(_profile!['bio'], style: const TextStyle(fontSize: 14, height: 1.45)),
                      ],
                      const SizedBox(height: 16),
                      Row(children: [
                        _Stat(num: _posts.length + _videos.length, label: 'Posts'),
                        const SizedBox(width: 28),
                        _Stat(num: _followers, label: 'Followers'),
                        const SizedBox(width: 28),
                        _Stat(num: _following, label: 'Following'),
                      ]),
                    ]),
                  ),
                  // Tabs
                  Row(children: ['posts', 'reels'].map((t) {
                    final active = _tab == t;
                    return Expanded(child: GestureDetector(
                      onTap: () => setState(() => _tab = t),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: active ? AppColors.blue : Colors.transparent, width: 2)),
                        ),
                        alignment: Alignment.center,
                        child: Text(t[0].toUpperCase() + t.substring(1),
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: active ? AppColors.blue : AppColors.muted)),
                      ),
                    ));
                  }).toList()),
                ]),
              )),
              // Content
              if (_tab == 'posts')
                _posts.isEmpty
                    ? const SliverFillRemaining(child: Center(child: Text('No posts yet 📝', style: TextStyle(color: AppColors.muted))))
                    : SliverList(delegate: SliverChildBuilderDelegate(
                        (_, i) => _PostItem(post: _posts[i] as Map<String, dynamic>),
                        childCount: _posts.length,
                      )),
              if (_tab == 'reels')
                _videos.isEmpty
                    ? const SliverFillRemaining(child: Center(child: Text('No reels yet 🎬', style: TextStyle(color: AppColors.muted))))
                    : SliverList(delegate: SliverChildBuilderDelegate(
                        (_, i) => _ReelItem(video: _videos[i] as Map<String, dynamic>),
                        childCount: _videos.length,
                      )),
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
          if (_toast.isNotEmpty)
            Positioned(
              top: 60, left: 0, right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(12)),
                  child: Text(_toast, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final int num;
  final String label;
  const _Stat({required this.num, required this.label});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('$num', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
    Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
  ]);
}

class _PostItem extends StatelessWidget {
  final Map<String, dynamic> post;
  const _PostItem({required this.post});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: AppColors.surface, border: Border.all(color: AppColors.border, width: 1.5), borderRadius: BorderRadius.circular(14)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if ((post['content'] ?? '').toString().isNotEmpty)
        Padding(padding: const EdgeInsets.all(14), child: Text(post['content'], style: const TextStyle(fontSize: 15, height: 1.45))),
      if ((post['image_url'] ?? '').toString().isNotEmpty)
        CachedNetworkImage(imageUrl: post['image_url'], width: double.infinity, height: 260, fit: BoxFit.cover),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(children: [
          const Icon(Icons.favorite_border, size: 16, color: AppColors.muted),
          const SizedBox(width: 5),
          Text('${(post['likes'] as List?)?.length ?? 0}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(width: 14),
          const Icon(Icons.chat_bubble_outline, size: 16, color: AppColors.muted),
          const SizedBox(width: 5),
          Text('${(post['comments'] as List?)?.length ?? 0}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ]),
      ),
    ]),
  );
}

class _ReelItem extends StatefulWidget {
  final Map<String, dynamic> video;
  const _ReelItem({required this.video});
  @override
  State<_ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends State<_ReelItem> {
  VideoPlayerController? _ctrl;
  bool _init = false;
  @override
  void initState() {
    super.initState();
    _ctrl = VideoPlayerController.networkUrl(Uri.parse(widget.video['video_url']))
      ..initialize().then((_) { if (mounted) setState(() => _init = true); });
  }
  @override
  void dispose() { _ctrl?.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: AppColors.surface, border: Border.all(color: AppColors.border, width: 1.5), borderRadius: BorderRadius.circular(14)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GestureDetector(
        onTap: () => setState(() { _ctrl!.value.isPlaying ? _ctrl!.pause() : _ctrl!.play(); }),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          child: SizedBox(height: 260, width: double.infinity,
            child: _init
                ? Stack(children: [
                    VideoPlayer(_ctrl!),
                    if (!_ctrl!.value.isPlaying) const Center(child: Icon(Icons.play_circle_fill, color: Colors.white, size: 52)),
                  ])
                : Container(color: Colors.black12, child: const Center(child: CircularProgressIndicator(color: AppColors.blue))),
          ),
        ),
      ),
      if ((widget.video['caption'] ?? '').toString().isNotEmpty)
        Padding(padding: const EdgeInsets.all(12), child: Text(widget.video['caption'], style: const TextStyle(fontSize: 14))),
    ]),
  );
}
