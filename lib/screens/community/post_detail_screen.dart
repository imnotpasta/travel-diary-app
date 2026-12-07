import 'package:flutter/material.dart';
import '../../models/community_post.dart';
import '../../services/auth_service.dart';
import '../../services/realtime_db_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';

class PostDetailScreen extends StatefulWidget {
  final String postId;
  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _realtimeDb = RealtimeDbService();
  final _auth = AuthService();
  final _commentCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _isSending = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSending = true);
    final user = _auth.currentUser;
    final comment = PostComment(
      id: 'cmt_${DateTime.now().millisecondsSinceEpoch}',
      authorName: user?.displayName ?? 'Du khách',
      authorAvatar: user?.photoUrl ?? '',
      text: text,
      createdAt: DateTime.now(),
    );

    await _realtimeDb.addComment(widget.postId, comment);
    _commentCtrl.clear();

    if (mounted) {
      setState(() => _isSending = false);
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết & Bình luận Realtime')),
      body: StreamBuilder<CommunityPost?>(
        stream: _realtimeDb.watchPostDetail(widget.postId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final post = snapshot.data;
          if (post == null) return const Center(child: Text('Bài viết không tồn tại!'));

          return Column(
            children: [
              Expanded(
                child: ListView(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ClipOval(
                        child: AppImage(imagePath: post.authorAvatar, width: 42, height: 42, fit: BoxFit.cover),
                      ),
                      title: Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${post.destination} • ${Formatters.formatDateTime(post.createdAt)}'),
                    ),
                    const SizedBox(height: 8),
                    Text(post.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(post.content, style: const TextStyle(fontSize: 15, height: 1.5)),
                    if (post.imageUrl.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: AppImage(imagePath: post.imageUrl, fit: BoxFit.cover),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.favorite, color: Colors.redAccent),
                          onPressed: () => _realtimeDb.toggleLike(post.id),
                        ),
                        Text('${post.likes} lượt thích', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 24),
                    Text('Bình luận thời gian thực (${post.comments.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    if (post.comments.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: Text('Chưa có bình luận nào.')),
                      )
                    else
                      ...post.comments.map((c) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: ClipOval(
                                child: AppImage(imagePath: c.authorAvatar, width: 32, height: 32, fit: BoxFit.cover),
                              ),
                              title: Text(c.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              subtitle: Text(c.text),
                              trailing: Text(Formatters.formatDateTime(c.createdAt),
                                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ),
                          )),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentCtrl,
                          decoration: const InputDecoration(hintText: 'Nhập bình luận realtime...'),
                          onSubmitted: (_) => _sendComment(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: _isSending
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send, color: Colors.teal),
                        onPressed: _isSending ? null : _sendComment,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
