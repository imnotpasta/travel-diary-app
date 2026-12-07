import 'package:flutter/material.dart';
import '../../models/community_post.dart';
import '../../services/auth_service.dart';
import '../../services/realtime_db_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';
import '../../widgets/image_picker_widget.dart';
import 'post_detail_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final _realtimeDb = RealtimeDbService();
  final _auth = AuthService();

  void _showCreatePostDialog() {
    final titleCtrl = TextEditingController();
    final destCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<CommunityPost>>(
        stream: _realtimeDb.watchPostsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: Colors.teal));
          }
          if (snapshot.hasError) {
            return Center(child: Text('Lỗi: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }
          final posts = snapshot.data ?? [];
          if (posts.isEmpty) {
            return Center(
              child: ElevatedButton(
                onPressed: _showCreatePostDialog,
                child: const Text('Hãy là người đầu tiên chia sẻ'),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: posts.length,
            itemBuilder: (context, index) => _buildPostCard(context, posts[index]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreatePostDialog,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Chia sẻ địa điểm'),
      ),
    );
  }

  Widget _buildPostCard(BuildContext context, CommunityPost post) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PostDetailScreen(postId: post.id)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: ClipOval(
                child: AppImage(imagePath: post.authorAvatar, width: 40, height: 40, fit: BoxFit.cover),
              ),
              title: Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${post.destination} • ${Formatters.formatDateTime(post.createdAt)}'),
            ),
            if (post.imageUrl.isNotEmpty)
              AppImage(imagePath: post.imageUrl, height: 190, width: double.infinity, fit: BoxFit.cover),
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
