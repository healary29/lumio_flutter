import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../supabase_config.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/lumio_avatar.dart';

class ReelsScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  const ReelsScreen({super.key, required this.me});
  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  List<Map<String, dynamic>> _videos = [];
  bool _loading = true;
  int _activeIndex = 0;
  bool _showUpload = false;
  final _captionCtrl = TextEditingController();
  XFile? _videoFile;
  bool _uploading = false;
  final Map<String, TextEditingController> _commentCtrls = {};

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final res = await supabase.from('videos')
        .select('*, profiles(*), video_likes(user_id), video_comments(id, content, created_at, profiles(*))')
        .order('created_at', ascending: false);
    if (mounted) setState(() {
      _videos = List<Map<String, dynamic>>.from(res as List);
      _loading = false;
    });
  }

  Future<void> _toggleLike(Map<String, dynamic> v) async {
    final likes = (v['video_likes'] as List?) ?? [];
    final liked = likes.any((l) => l['user_id'] == widget.me['id']);
    if (liked) await supabase.from('video_likes').delete().eq('video_id', v['id']).eq('user_id', widget.me['id']);
    else await supabase.from('video_likes').insert({'video_id': v['id'], 'user_id': widget.me['id']});
    _load();
  }

  Future<void> _addComment(String videoId) async {
    final ctrl = _commentCtrls[videoId];
    final text = ctrl?.text.trim() ?? '';
    if (text.isEmpty) return;
    await supabase.from('video_comments').insert({'video_id': videoId, 'user_id': widget.me['id'], 'content': text});
    ctrl?.clear();
    _load();
  }

  Future<void> _pickVideo() async {
    final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (file != null) setState(() => _videoFile = file);
  }

  Future<void> _uploadReel() async {
    if (_videoFile == null) return;
    setState(() => _uploading = true);
    final bytes = await _videoFile!.readAsBytes();
    final path = '${widget.me['id']}/${DateTime.now().millisecondsSinceEpoch}.mp4';
    await supabase.storage.from('videos').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'video/mp4'));
    final url = supabase.storage.from('videos').getPublicUrl(path);
    await supabase.from('videos').insert({'user_id': widget.me['id'], 'caption': _captionCtrl.text.trim(), 'video_url': url});
    setState(() { _videoFile = null; _uploading = false; _showUpload = false; });
    _captionCtrl.clear();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.blue))
              : _videos.isEmpty
                  ? const Center(child: Text('No reels yet 🎬', style: TextStyle(color: Colors.white, fontSize: 16)))
                  : PageView.builder(
                      scrollDirection: Axis.vertical,
                      itemCount: _videos.length,
                      onPageChanged: (i) => setState(() => _activeIndex = i),
                      itemBuilder: (_, i) => _ReelPage(
                        video: _videos[i],
                        isActive: i == _activeIndex,
                        me: widget.me,
                        onLike: _toggleLike,
                        onComment: _addComment,
                        commentCtrl: _commentCtrls.putIfAbsent(_videos[i]['id'], () => TextEditingController()),
                        onProfile: (user) {
                          if (user['id'] == widget.me['id']) return;
                          Navigator.pushNamed(context, '/user_profile', arguments: user['id']);
                        },
                      ),
                    ),
          // Upload FAB
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 16,
            child: GestureDetector(
              onTap: () => setState(() => _showUpload = true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(999)),
                child: const Row(
                  children: [
                    Icon(Icons.add, color: Colors.white, size: 18),
                    SizedBox(width: 5),
                    Text('Upload', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
          // Upload modal
          if (_showUpload)
            GestureDetector(
              onTap: () => setState(() { _showUpload = false; _videoFile = null; }),
              child: Container(color: Colors.black54),
            ),
          if (_showUpload)
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).padding.bottom + 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('📹 Upload a Reel', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 20),
                  if (_videoFile == null)
                    GestureDetector(
                      onTap: _pickVideo,
                      child: Container(
                        width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 36),
                        decoration: BoxDecoration(border: Border.all(color: AppColors.border, width: 2, style: BorderStyle.solid), borderRadius: BorderRadius.circular(14)),
                        child: const Column(children: [
                          Text('🎬', style: TextStyle(fontSize: 32)),
                          SizedBox(height: 8),
                          Text('Tap to choose video', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          SizedBox(height: 4),
                          Text('Max 60 seconds', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                        ]),
                      ),
                    )
                  else ...[
                    Container(
                      height: 160, width: double.infinity,
                      decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(12)),
                      child: const Center(child: Icon(Icons.check_circle, color: AppColors.green, size: 48)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _captionCtrl,
                      decoration: const InputDecoration(hintText: 'Add a caption…'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() { _showUpload = false; _videoFile = null; }),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border, width: 1.5), padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
                        child: const Text('Cancel', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    if (_videoFile != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _uploading ? null : _uploadReel,
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.blue, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
                          child: _uploading
                              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text('Post Reel 🎬', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ]),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReelPage extends StatefulWidget {
  final Map<String, dynamic> video;
  final bool isActive;
  final Map<String, dynamic> me;
  final void Function(Map<String, dynamic>) onLike;
  final void Function(String) onComment;
  final TextEditingController commentCtrl;
  final void Function(Map<String, dynamic>) onProfile;
  const _ReelPage({required this.video, required this.isActive, required this.me, required this.onLike, required this.onComment, required this.commentCtrl, required this.onProfile});
  @override
  State<_ReelPage> createState() => _ReelPageState();
}

class _ReelPageState extends State<_ReelPage> {
  VideoPlayerController? _ctrl;
  bool _init = false;
  bool _muted = true;
  bool _showComments = false;

  @override
  void initState() {
    super.initState();
    _ctrl = VideoPlayerController.networkUrl(Uri.parse(widget.video['video_url']))
      ..initialize().then((_) {
        if (mounted) setState(() => _init = true);
        if (widget.isActive) _ctrl!.play();
      });
  }

  @override
  void didUpdateWidget(_ReelPage old) {
    super.didUpdateWidget(old);
    if (_ctrl == null || !_init) return;
    if (widget.isActive && !_ctrl!.value.isPlaying) _ctrl!.play();
    else if (!widget.isActive && _ctrl!.value.isPlaying) { _ctrl!.pause(); _ctrl!.seekTo(Duration.zero); }
  }

  @override
  void dispose() { _ctrl?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final likes = (widget.video['video_likes'] as List?) ?? [];
    final comments = (widget.video['video_comments'] as List?) ?? [];
    final liked = likes.any((l) => l['user_id'] == widget.me['id']);

    return SizedBox(
      height: h,
      child: Stack(children: [
        // Video
        GestureDetector(
          onTap: () {
            if (!_init) return;
            setState(() { _ctrl!.value.isPlaying ? _ctrl!.pause() : _ctrl!.play(); });
          },
          child: SizedBox.expand(
            child: _init
                ? FittedBox(fit: BoxFit.cover, child: SizedBox(width: _ctrl!.value.size.width, height: _ctrl!.value.size.height, child: VideoPlayer(_ctrl!)))
                : Container(color: Colors.black, child: const Center(child: CircularProgressIndicator(color: Colors.white))),
          ),
        ),
        // Pause overlay
        if (_init && !_ctrl!.value.isPlaying)
          Center(child: Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(36)),
            child: const Icon(Icons.play_arrow, color: Colors.white, size: 40),
          )),
        // Mute button
        Positioned(
          top: 60, right: 16,
          child: GestureDetector(
            onTap: () { setState(() => _muted = !_muted); _ctrl?.setVolume(_muted ? 0 : 1); },
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20)),
              child: Icon(_muted ? Icons.volume_off : Icons.volume_up, color: Colors.white, size: 20),
            ),
          ),
        ),
        // Bottom info
        Positioned(
          bottom: 80, left: 16, right: 80,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              onTap: () => widget.onProfile(widget.video['profiles'] as Map<String, dynamic>),
              child: Row(children: [
                LumioAvatar(profile: widget.video['profiles'] as Map<String, dynamic>?, size: 34),
                const SizedBox(width: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.video['profiles']?['name'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                  Text('@${widget.video['profiles']?['username'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ]),
            ),
            const SizedBox(height: 8),
            if ((widget.video['caption'] ?? '').toString().isNotEmpty)
              Text(widget.video['caption'], style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4)),
            const SizedBox(height: 4),
            Text(timeAgo(widget.video['created_at']), style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ]),
        ),
        // Right actions
        Positioned(
          right: 12, bottom: 100,
          child: Column(children: [
            _ReelAction(
              icon: liked ? Icons.favorite : Icons.favorite_border,
              color: liked ? AppColors.red : Colors.white,
              label: '${likes.length}',
              onTap: () => widget.onLike(widget.video),
            ),
            const SizedBox(height: 20),
            _ReelAction(
              icon: Icons.chat_bubble_outline,
              color: Colors.white,
              label: '${comments.length}',
              onTap: () => setState(() => _showComments = true),
            ),
            const SizedBox(height: 20),
            _ReelAction(icon: Icons.share_outlined, color: Colors.white, label: 'Share', onTap: () {}),
          ]),
        ),
        // Comments drawer
        if (_showComments) ...[
          GestureDetector(
            onTap: () => setState(() => _showComments = false),
            child: Container(color: Colors.black54),
          ),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.65,
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(children: [
                Container(margin: const EdgeInsets.only(top: 12, bottom: 8), width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    const Text('Comments', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _showComments = false)),
                  ]),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: comments.isEmpty
                        ? [const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No comments yet', style: TextStyle(color: AppColors.muted))))]
                        : comments.map<Widget>((c) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              LumioAvatar(profile: c['profiles'] as Map<String, dynamic>?, size: 30),
                              const SizedBox(width: 8),
                              Expanded(child: Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(12)),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(c['profiles']?['name'] ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text(c['content'] ?? '', style: const TextStyle(fontSize: 13)),
                                ]),
                              )),
                            ]),
                          )).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: Row(children: [
                    LumioAvatar(profile: widget.me, size: 30),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(
                      controller: widget.commentCtrl,
                      decoration: InputDecoration(
                        hintText: 'Add a comment…',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.border)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        isDense: true,
                      ),
                      onSubmitted: (_) { widget.onComment(widget.video['id']); setState(() => _showComments = false); },
                    )),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () { widget.onComment(widget.video['id']); setState(() => _showComments = false); },
                      child: Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(999)),
                        child: const Icon(Icons.send, color: Colors.white, size: 16),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ],
      ]),
    );
  }
}

class _ReelAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _ReelAction({required this.icon, required this.color, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(children: [
      Container(
        width: 44, height: 44,
        decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(22)),
        child: Icon(icon, color: color, size: 24),
      ),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
    ]),
  );
}
