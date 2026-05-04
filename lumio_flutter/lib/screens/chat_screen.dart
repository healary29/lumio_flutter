import 'package:flutter/material.dart';
import '../supabase_config.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/lumio_avatar.dart';

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  final Map<String, dynamic> user;
  const ChatScreen({super.key, required this.me, required this.user});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<Map<String, dynamic>> _msgs = [];
  bool _loading = true;
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _load();
    _channel = supabase.channel('chat-${widget.me['id']}-${widget.user['id']}')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'messages',
        callback: (_) => _load(),
      )
      .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final me = widget.me['id'];
    final other = widget.user['id'];
    final res = await supabase.from('messages').select('*')
      .or('and(sender_id.eq.$me,receiver_id.eq.$other),and(sender_id.eq.$other,receiver_id.eq.$me)')
      .order('created_at', ascending: true);
    if (mounted) setState(() {
      _msgs = List<Map<String, dynamic>>.from(res as List);
      _loading = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    await supabase.from('messages').insert({'sender_id': widget.me['id'], 'receiver_id': widget.user['id'], 'content': text});
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.chevron_left, color: AppColors.blue, size: 28), onPressed: () => Navigator.pop(context)),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, '/user_profile', arguments: widget.user['id']),
                    child: Row(children: [
                      LumioAvatar(profile: widget.user, size: 36),
                      const SizedBox(width: 10),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(widget.user['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        Text('@${widget.user['username'] ?? ''}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ]),
                    ]),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/user_profile', arguments: widget.user['id']),
                    child: const Text('Profile', style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.blue))
                  : _msgs.isEmpty
                      ? Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            LumioAvatar(profile: widget.user, size: 72),
                            const SizedBox(height: 14),
                            Text(widget.user['name'] ?? '', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            const Text('Say hi to start the conversation 👋', style: TextStyle(color: AppColors.muted)),
                          ]),
                        )
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(16),
                          itemCount: _msgs.length,
                          itemBuilder: (_, i) {
                            final m = _msgs[i];
                            final isMine = m['sender_id'] == widget.me['id'];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                mainAxisAlignment: isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  if (!isMine) ...[
                                    LumioAvatar(profile: widget.user, size: 28),
                                    const SizedBox(width: 6),
                                  ],
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: isMine ? AppColors.blue : AppColors.surface,
                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(18),
                                          topRight: const Radius.circular(18),
                                          bottomLeft: Radius.circular(isMine ? 18 : 4),
                                          bottomRight: Radius.circular(isMine ? 4 : 18),
                                        ),
                                        border: isMine ? null : Border.all(color: AppColors.border),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                        children: [
                                          Text(m['content'] ?? '',
                                              style: TextStyle(color: isMine ? Colors.white : AppColors.textPrimary, fontSize: 14, height: 1.4)),
                                          const SizedBox(height: 3),
                                          Text(timeAgo(m['created_at']),
                                              style: TextStyle(color: isMine ? Colors.white54 : AppColors.muted, fontSize: 10)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
            // Input bar
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  LumioAvatar(profile: widget.me, size: 32),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      maxLines: null,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Message ${(widget.user['name'] as String?)?.split(' ').first ?? ''}…',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _send,
                    child: Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(999)),
                      child: const Icon(Icons.send, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
