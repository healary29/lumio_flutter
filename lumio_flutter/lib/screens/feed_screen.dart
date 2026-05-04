import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import '../supabase_config.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/lumio_avatar.dart';

class FeedScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  const FeedScreen({super.key, required this.me});
  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;
  bool _posting = false;
  final _textCtrl = TextEditingController();
  XFile? _mediaFile;
  String? _mediaType;
  final Map<String, bool> _openComments = {};
  final Map<String, TextEditingController> _commentCtrls = {};
  String _toast = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _showToast(String msg) {
    setState(() => _toast = msg);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _toast = '');
    });
  }

  Future<void> _load() async {
    final res = await supabase.from('posts').select(
        '*, profiles(*), likes(user_id), comments(id, content, created_at, profiles(*))').order('created_at', ascending: false).limit(30);
    final vRes = await supabase.from('videos').select(
        '*, profiles(*), video_likes(user_id), video_comments(id, content, created_at, profiles(*))').order('created_at', ascending: false).limit(20);
    final posts = (res as List).map((p) => {...(p as Map<String, dynamic>), '_t': 'post'}).toList();
    final videos = (vRes as List).map((v) => {...(v as Map<String, dynamic>), '_t': 'video'}).toList();
    final all = [...posts, ...videos];
    all.sort((a, b) => (b['created_at'] as String).compareTo(a['created_at'] as String));
    if (mounted) setState(() { _posts = List<Map<String, dynamic>>.from(all); _loading = false; });
  }

  Future<void> _pickMedia(String type) async {
    final picker = ImagePicker();
    XFile? file;
    if (type == 'image') {
      file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    } else {
      file = await picker.pickVideo(source: ImageSource.gallery);
    }
    if (file != null) setState(() { _mediaFile = file; _mediaType = type; });
  }

  Future<void> _submit() async {
    if (_textCtrl.text.trim().isEmpty && _mediaFile == null) return;
    setState(() => _posting = true);
    try {
      if (_mediaType == 'video') {
        final bytes = await _mediaFile!.readAsBytes();
        final path = '${widget.me['id']}/${DateTime.now().millisecondsSinceEpoch}.mp4';
        await supabase.storage.from('videos').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'video/mp4'));
        final url = supabase.storage.from('videos').getPublicUrl(path);
        await supabase.from('videos').insert({'user_id': widget.me['id'], 'caption': _textCtrl.text.trim(), 'video_url': url});
      } else {
        String imageUrl = '';
        if (_mediaFile != null) {
          final bytes = await _mediaFile!.readAsBytes();
          final ext = _mediaFile!.name.split('.').last;
          final path = '${widget.me['id']}/${DateTime.now().millisecondsSinceEpoch}.$ext';
          await supabase.storage.from('posts').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: 'image/$ext'));
          imageUrl = supabase.storage.from('posts').getPublicUrl(path);
        }
        await supabase.from('posts').insert({'user_id': widget.me['id'], 'content': _textCtrl.text.trim(), 'image_url': imageUrl});
      }
      _textCtrl.clear();
      setState(() { _mediaFile = null; _mediaType = null; });
      _showToast('Posted! ✓');
      _load();
    } catch (e) {
      _showToast('Error: $e');
    }
    if (mounted) setState(() => _posting = false);
  }

  Future<void> _toggleLike(Map<String, dynamic> item) async {
    final isVid = item['_t'] == 'video';
    final tbl = isVid ? 'video_likes' : 'likes';
    final idf = isVid ? 'video_id' : 'post_id';
    final likes = (isVid ? item['video_likes'] : item['likes']) as List? ?? [];
    final liked = likes.any((l) => l['user_id'] == widget.me['id']);
    if (liked) {
      await supabase.from(tbl).delete().eq(idf, item['id']).eq('user_id', widget.me['id']);
    } else {
      await supabase.from(tbl).insert({idf: item['id'], 'user_id': widget.me['id']});
    }
    _load();
  }

  Future<void> _addComment(Map<String, dynamic> item) async {
    final ctrl = _commentCtrls[item['id']];
    final text = ctrl?.text.trim() ?? '';
    if (text.isEmpty) return;
    final isVid = item['_t'] == 'video';
    final tbl = isVid ? 'video_comments' : 'comments';
    final idf = isVid ? 'video_id' : 'post_id';
    await supabase.from(tbl).insert({idf: item['id'], 'user_id': widget.me['id'], 'content': text});
    ctrl?.clear();
    _load();
  }

  void _goProfile(BuildContext context, Map<String, dynamic>? user) {
    if (user == null) return;
    if (user['id'] == widget.me['id']) {
      // Let tab navigator handle it
    } else {
      Navigator.pushNamed(context, '/user_profile', arguments: user['id']);
    }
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
                // Header
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Text('Lumio',
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.blue, letterSpacing: -0.5)),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pushNamed(context, '/notifications'),
                        icon: const Icon(Icons.notifications_outlined, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator(color: AppColors.blue))
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: AppColors.blue,
                          child: ListView.builder(
                            padding: const EdgeInsets.only(bottom: 20),
                            itemCount: _posts.length + 1,
                            itemBuilder: (ctx, i) {
                              if (i == 0) return _CreateCard();
                              return _PostCard(item: _posts[i - 1]);
                            },
                          ),
                        ),
                ),
              ],
            ),
            if (_toast.isNotEmpty)
              Positioned(
                top: 70,
                left: 0, right: 0,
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

  Widget _CreateCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LumioAvatar(profile: widget.me, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _textCtrl,
                  maxLines: null,
                  decoration: InputDecoration(
                    hintText: "What's on your mind, ${(widget.me['name'] as String?)?.split(' ').first ?? ''}?",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.blue, width: 2)),
                    fillColor: AppColors.bg,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ),
            ],
          ),
          if (_mediaFile != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _mediaType == 'image'
                        ? Image.network(_mediaFile!.path, height: 180, width: double.infinity, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(height: 180, color: AppColors.border))
                        : Container(height: 100, color: Colors.black12, child: const Center(child: Icon(Icons.videocam, size: 40, color: AppColors.muted))),
                  ),
                  Positioned(
                    top: 8, right: 8,
                    child: GestureDetector(
                      onTap: () => setState(() { _mediaFile = null; _mediaType = null; }),
                      child: Container(
                        width: 28, height: 28,
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.close, color: Colors.white, size: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              _MediaBtn(icon: Icons.image_outlined, label: 'Photo', active: _mediaType == 'image', onTap: () => _pickMedia('image')),
              const SizedBox(width: 8),
              _MediaBtn(icon: Icons.videocam_outlined, label: 'Video', active: _mediaType == 'video', onTap: () => _pickMedia('video')),
              const Spacer(),
              ElevatedButton(
                onPressed: _posting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                child: _posting ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Post', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _PostCard({required Map<String, dynamic> item}) {
    final isVid = item['_t'] == 'video';
    final likes = (isVid ? item['video_likes'] : item['likes']) as List? ?? [];
    final comments = (isVid ? item['video_comments'] : item['comments']) as List? ?? [];
    final liked = likes.any((l) => l['user_id'] == widget.me['id']);
    final showC = _openComments[item['id']] ?? false;
    _commentCtrls.putIfAbsent(item['id'], () => TextEditingController());

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: Row(
              children: [
                LumioAvatar(profile: item['profiles'] as Map<String, dynamic>?, size: 40,
                    onTap: () => _goProfile(context, item['profiles'] as Map<String, dynamic>?)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['profiles']?['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
                      Text('@${item['profiles']?['username'] ?? ''} · ${timeAgo(item['created_at'])}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ],
                  ),
                ),
                if (isVid)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(999)),
                    child: const Row(
                      children: [
                        Icon(Icons.videocam, color: Colors.white, size: 12),
                        SizedBox(width: 4),
                        Text('Video', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // Body
          if ((item['content'] ?? item['caption'] ?? '').toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Text(item['content'] ?? item['caption'] ?? '',
                  style: const TextStyle(fontSize: 15, color: AppColors.textPrimary, height: 1.45)),
            ),
          // Image
          if (!isVid && (item['image_url'] ?? '').toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: CachedNetworkImage(
                imageUrl: item['image_url'],
                width: double.infinity,
                height: 300,
                fit: BoxFit.cover,
              ),
            ),
          // Video placeholder (video_player init is async; show thumbnail)
          if (isVid && (item['video_url'] ?? '').toString().isNotEmpty)
            _VideoThumb(url: item['video_url']),
          // Actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: [
                _ActionBtn(
                  icon: liked ? Icons.favorite : Icons.favorite_border,
                  color: liked ? AppColors.red : AppColors.muted,
                  label: '${likes.length}',
                  onTap: () => _toggleLike(item),
                ),
                _ActionBtn(
                  icon: Icons.chat_bubble_outline,
                  color: AppColors.muted,
                  label: '${comments.length}',
                  onTap: () => setState(() => _openComments[item['id']] = !showC),
                ),
                _ActionBtn(
                  icon: Icons.share_outlined,
                  color: AppColors.muted,
                  onTap: () {},
                ),
              ],
            ),
          ),
          // Comments
          if (showC)
            Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border2, width: 1.5)),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  ...comments.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LumioAvatar(profile: c['profiles'] as Map<String, dynamic>?, size: 28),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(12)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c['profiles']?['name'] ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(c['content'] ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
                  Row(
                    children: [
                      LumioAvatar(profile: widget.me, size: 28),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _commentCtrls[item['id']],
                          decoration: InputDecoration(
                            hintText: 'Write a comment…',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.border)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.border)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            isDense: true,
                          ),
                          onSubmitted: (_) => _addComment(item),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _addComment(item),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(999)),
                          child: const Text('Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MediaBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _MediaBtn({required this.icon, required this.label, required this.active, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: active ? AppColors.blueLight : AppColors.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: active ? AppColors.blue : AppColors.muted),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 13, color: active ? AppColors.blue : AppColors.muted, fontWeight: FontWeight.w500)),
        ],
      ),
    ),
  );
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String? label;
  final VoidCallback onTap;
  const _ActionBtn({required this.icon, required this.color, this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          if (label != null) ...[
            const SizedBox(width: 5),
            Text(label!, style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w500)),
          ],
        ],
      ),
    ),
  );
}

class _VideoThumb extends StatefulWidget {
  final String url;
  const _VideoThumb({required this.url});
  @override
  State<_VideoThumb> createState() => _VideoThumbState();
}

class _VideoThumbState extends State<_VideoThumb> {
  VideoPlayerController? _ctrl;
  bool _init = false;

  @override
  void initState() {
    super.initState();
    _ctrl = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) { if (mounted) setState(() => _init = true); });
  }

  @override
  void dispose() { _ctrl?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (!_init) {
      return Container(height: 240, color: Colors.black12, child: const Center(child: CircularProgressIndicator(color: AppColors.blue)));
    }
    return GestureDetector(
      onTap: () {
        setState(() {
          _ctrl!.value.isPlaying ? _ctrl!.pause() : _ctrl!.play();
        });
      },
      child: SizedBox(
        height: 240,
        width: double.infinity,
        child: Stack(
          children: [
            VideoPlayer(_ctrl!),
            if (!_ctrl!.value.isPlaying)
              const Center(child: Icon(Icons.play_circle_fill, color: Colors.white, size: 52)),
          ],
        ),
      ),
    );
  }
}
