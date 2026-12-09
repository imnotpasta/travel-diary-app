import 'package:flutter/material.dart';
import '../../models/community_post.dart';
import '../../services/auth_service.dart';
import '../../services/realtime_db_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';

/// Màn hình chi tiết bài viết cộng đồng và bình luận thời gian thực (Realtime).
/// Sử dụng StatefulWidget để quản lý TextEditingController, ScrollController và StreamBuilder.
class PostDetailScreen extends StatefulWidget {
  /// ID của bài viết cần theo dõi chi tiết.
  final String postId;
  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

/// State của [PostDetailScreen], xử lý gửi bình luận mới và tự động cuộn xuống cuối danh sách.
class _PostDetailScreenState extends State<PostDetailScreen> {
  // Dịch vụ thao tác dữ liệu Realtime DB
  final _realtimeDb = RealtimeDbService();
  // Dịch vụ xác thực lấy thông tin người bình luận
  final _auth = AuthService();
  // Controller quản lý nội dung ô nhập bình luận
  final _commentCtrl = TextEditingController();
  // Controller điều khiển vị trí cuộn của danh sách chi tiết & bình luận
  final _scrollCtrl = ScrollController();
  // Cờ đánh dấu đang gửi bình luận để tránh bấm gửi nhiều lần
  bool _isSending = false;

  /// Giải phóng bộ nhớ của TextEditingController và ScrollController khi rời màn hình.
  @override
  void dispose() {
    _commentCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  /// Gửi bình luận mới lên [RealtimeDbService], xóa trắng ô nhập và cuộn mượt xuống cuối danh sách.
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
      // Đợi 100ms để ListView cập nhật item mới rồi mới cuộn xuống cuối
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

  /// Xây dựng giao diện chi tiết bài viết, danh sách bình luận (StreamBuilder) và thanh nhập bình luận cố định ở đáy.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết & Bình luận Realtime')),
      // StreamBuilder lắng nghe chi tiết bài viết theo postId theo thời gian thực
      body: StreamBuilder<CommunityPost?>(
        stream: _realtimeDb.watchPostDetail(widget.postId),
        builder: (context, snapshot) {
          // Hiển thị loading khi đang tải dữ liệu lần đầu
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final post = snapshot.data;
          if (post == null) return const Center(child: Text('Bài viết không tồn tại!'));

          return Column(
            children: [
              // Phần nội dung bài viết và danh sách bình luận có thể cuộn
              Expanded(
                child: ListView(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Thông tin tác giả, địa điểm và thời gian đăng
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ClipOval(
                        child: AppImage(imagePath: post.authorAvatar, width: 42, height: 42, fit: BoxFit.cover),
                      ),
                      title: Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${post.destination} • ${Formatters.formatDateTime(post.createdAt)}'),
                    ),
                    const SizedBox(height: 8),
                    // Tiêu đề và nội dung đầy đủ của bài viết
                    Text(post.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(post.content, style: const TextStyle(fontSize: 15, height: 1.5)),
                    // Ảnh đính kèm bài viết (nếu có)
                    if (post.imageUrl.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: AppImage(imagePath: post.imageUrl, fit: BoxFit.cover),
                      ),
                    ],
                    const SizedBox(height: 8),
                    // Hàng nút thả tim và đếm số lượt thích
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
                    // Khu vực danh sách bình luận thời gian thực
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
              // Thanh nhập bình luận ghim ở cạnh dưới màn hình (tránh vùng tai thỏ/thanh điều hướng bằng SafeArea)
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
