import 'package:flutter/material.dart';
import '../../models/community_post.dart';
import '../../services/auth_service.dart';
import '../../services/realtime_db_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';
import '../../widgets/image_picker_widget.dart';
import 'post_detail_screen.dart';

/// Màn hình Cộng đồng Du lịch, hiển thị danh sách bài viết chia sẻ địa điểm theo thời gian thực.
/// Sử dụng StatefulWidget kết hợp StreamBuilder để lắng nghe dữ liệu từ [RealtimeDbService].
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

/// State của [CommunityScreen], quản lý kết nối Realtime DB, xác thực và hộp thoại đăng bài.
class _CommunityScreenState extends State<CommunityScreen> {
  // Dịch vụ thao tác với cơ sở dữ liệu thời gian thực
  final _realtimeDb = RealtimeDbService();
  // Dịch vụ xác thực để lấy thông tin người dùng hiện tại khi đăng bài
  final _auth = AuthService();

  /// Hiển thị hộp thoại (AlertDialog) cho phép người dùng tạo và đăng bài viết mới lên cộng đồng.
  void _showCreatePostDialog() {
    // Các controller quản lý ô nhập tiêu đề, địa điểm và nội dung bài viết
    final titleCtrl = TextEditingController();
    final destCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    // Ảnh mặc định nếu người dùng không chọn ảnh mới
    String imagePath = 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chia sẻ địa điểm du lịch'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Tiêu đề bài viết')),
              const SizedBox(height: 10),
              TextField(controller: destCtrl, decoration: const InputDecoration(labelText: 'Địa điểm / Tỉnh thành')),
              const SizedBox(height: 10),
              // Widget chọn ảnh, tự động chuyển sang Base64 để đồng bộ qua cloud
              ImagePickerWidget(
                label: 'Hình ảnh chia sẻ',
                initialImage: imagePath,
                convertToBase64ForCloud: true,
                onImageSelected: (path) => imagePath = path,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: contentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Nội dung chia sẻ'),
              ),
            ],
          ),
        ),
        actions: [
          // Nút hủy và đóng hộp thoại
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          // Nút kiểm tra dữ liệu và gửi bài viết mới lên Realtime DB
          ElevatedButton(
            onPressed: () async {
              // Bỏ qua nếu tiêu đề hoặc nội dung bị bỏ trống
              if (titleCtrl.text.trim().isEmpty || contentCtrl.text.trim().isEmpty) return;
              final user = _auth.currentUser;
              final post = CommunityPost(
                id: 'post_${DateTime.now().millisecondsSinceEpoch}',
                authorId: user?.uid ?? 'anon_user',
                authorName: user?.displayName ?? 'Du khách',
                authorAvatar: user?.photoUrl ?? '',
                title: titleCtrl.text.trim(),
                destination: destCtrl.text.trim().isEmpty ? 'Việt Nam' : destCtrl.text.trim(),
                content: contentCtrl.text.trim(),
                imageUrl: imagePath.trim(),
                createdAt: DateTime.now(),
              );
              await _realtimeDb.addPost(post);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã đăng bài lên Firebase Realtime!'), backgroundColor: Colors.teal),
                );
              }
            },
            child: const Text('Đăng bài'),
          ),
        ],
      ),
    );
  }

  /// Xây dựng giao diện danh sách bài viết cộng đồng bằng StreamBuilder.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // StreamBuilder lắng nghe luồng danh sách bài viết và tự động cập nhật UI khi có bài mới hoặc lượt thích mới
      body: StreamBuilder<List<CommunityPost>>(
        stream: _realtimeDb.watchPostsStream(),
        builder: (context, snapshot) {
          // Hiển thị vòng xoay tải trong lần đầu kết nối khi chưa có dữ liệu
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: Colors.teal));
          }
          // Hiển thị thông báo nếu stream gặp lỗi
          if (snapshot.hasError) {
            return Center(child: Text('Lỗi: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }
          final posts = snapshot.data ?? [];
          // Hiển thị nút khuyến khích đăng bài khi danh sách trống
          if (posts.isEmpty) {
            return Center(
              child: ElevatedButton(
                onPressed: _showCreatePostDialog,
                child: const Text('Hãy là người đầu tiên chia sẻ'),
              ),
            );
          }

          // Danh sách cuộn dọc hiển thị từng thẻ bài viết
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: posts.length,
            itemBuilder: (context, index) => _buildPostCard(context, posts[index]),
          );
        },
      ),
      // Nút nổi (FAB) để mở nhanh hộp thoại chia sẻ địa điểm mới
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreatePostDialog,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Chia sẻ địa điểm'),
      ),
    );
  }

  /// Xây dựng thẻ giao diện cho một bài viết cộng đồng, hỗ trợ nhấn để mở [PostDetailScreen] và thả tim.
  Widget _buildPostCard(BuildContext context, CommunityPost post) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Điều hướng sang màn hình chi tiết bài viết và bình luận khi người dùng chạm vào thẻ
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PostDetailScreen(postId: post.id)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Phần đầu thẻ: Ảnh đại diện tác giả, tên, địa điểm và thời gian đăng
            ListTile(
              leading: ClipOval(
                child: AppImage(imagePath: post.authorAvatar, width: 40, height: 40, fit: BoxFit.cover),
              ),
              title: Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${post.destination} • ${Formatters.formatDateTime(post.createdAt)}'),
            ),
            // Hình ảnh minh họa bài viết (nếu có)
            if (post.imageUrl.isNotEmpty)
              AppImage(imagePath: post.imageUrl, height: 190, width: double.infinity, fit: BoxFit.cover),
            // Phần nội dung: Tiêu đề, đoạn trích nội dung và thanh tương tác (Like / Bình luận)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(post.content, maxLines: 3, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      // Nút thả tim gọi toggleLike cập nhật trực tiếp lên Realtime DB
                      TextButton.icon(
                        onPressed: () => _realtimeDb.toggleLike(post.id),
                        icon: const Icon(Icons.favorite, color: Colors.redAccent, size: 20),
                        label: Text('${post.likes}'),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chat_bubble_outline, color: Colors.teal, size: 18),
                      const SizedBox(width: 4),
                      Text('${post.comments.length} bình luận'),
                      const Spacer(),
                      const Text('Chi tiết >', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                    ],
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
