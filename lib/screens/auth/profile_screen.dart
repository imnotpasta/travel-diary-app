import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../providers/trip_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/image_picker_widget.dart';
import 'login_screen.dart';

/// Màn hình Hồ sơ Du khách, hiển thị thông tin tài khoản Firebase Auth, thống kê chuyến đi và thao tác tài khoản.
/// Sử dụng StatefulWidget kết hợp StreamBuilder để lắng nghe thay đổi trạng thái đăng nhập theo thời gian thực.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

/// State của [ProfileScreen], quản lý dịch vụ xác thực và hộp thoại chỉnh sửa hồ sơ.
class _ProfileScreenState extends State<ProfileScreen> {
  // Dịch vụ xác thực Firebase Auth
  final AuthService _authService = AuthService();

  /// Hiển thị hộp thoại (AlertDialog) cho phép người dùng chỉnh sửa ảnh đại diện, tên, thành phố và tiểu sử.
  void _showEditProfileDialog(AppUser user) {
    // Khởi tạo các controller với dữ liệu hiện tại của người dùng
    final nameCtrl = TextEditingController(text: user.displayName);
    final cityCtrl = TextEditingController(text: user.homeCity);
    final bioCtrl = TextEditingController(text: user.bio);
    // Lưu đường dẫn/chuỗi ảnh đại diện được chọn
    String selectedPhoto = user.photoUrl ?? '';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cập nhật Hồ sơ Du khách'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Widget chọn ảnh đại diện, chuyển sang Base64 để lưu trữ đồng bộ trên cloud
              ImagePickerWidget(
                label: 'Ảnh đại diện (Avatar)',
                initialImage: selectedPhoto,
                convertToBase64ForCloud: true,
                onImageSelected: (path) {
                  selectedPhoto = path;
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên hiển thị'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cityCtrl,
                decoration: const InputDecoration(labelText: 'Thành phố cư trú'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bioCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Tiểu sử / Châm ngôn du lịch'),
              ),
            ],
          ),
        ),
        actions: [
          // Nút đóng hộp thoại mà không lưu thay đổi
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          // Nút lưu thông tin hồ sơ mới lên AuthService và đóng hộp thoại
          ElevatedButton(
            onPressed: () async {
              await _authService.updateProfile(
                displayName: nameCtrl.text.trim(),
                homeCity: cityCtrl.text.trim(),
                bio: bioCtrl.text.trim(),
                photoUrl: selectedPhoto.isNotEmpty ? selectedPhoto : user.photoUrl,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  /// Xây dựng giao diện hồ sơ dựa trên luồng [authStateChanges] từ StreamBuilder.
  @override
  Widget build(BuildContext context) {
    // Lắng nghe TripProvider để lấy tổng số chuyến đi và kỷ niệm ảnh cục bộ
    final tripProvider = context.watch<TripProvider>();

    return Scaffold(
      // StreamBuilder tự động cập nhật giao diện khi người dùng đăng nhập, đăng xuất hoặc cập nhật hồ sơ
      body: StreamBuilder<AppUser?>(
        // Tiêu chí Đề tài 10: duy trì phiên authStateChanges()
        stream: _authService.authStateChanges,
        builder: (context, snapshot) {
          final user = snapshot.data ?? _authService.currentUser;

          // Giao diện nhắc đăng nhập khi chưa có phiên người dùng
          if (user == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.account_circle_outlined, size: 72, color: Colors.teal),
                  const SizedBox(height: 16),
                  const Text('Bạn chưa đăng nhập tài khoản du khách'),
                  const SizedBox(height: 16),
                  // Điều hướng tới màn hình Đăng nhập
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    child: const Text('Đăng nhập / Đăng ký'),
                  ),
                ],
              ),
            );
          }

          // Giao diện chi tiết hồ sơ khi đã đăng nhập
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Khu vực Avatar hình tròn, Tên hiển thị, Email, Thành phố và Tiểu sử
                ClipOval(
                  child: SizedBox(
                    width: 100,
                    height: 100,
                    child: AppImage(
                      imagePath: user.photoUrl ?? '',
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorWidget: const CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.teal,
                        child: Icon(Icons.person, size: 50, color: Colors.white),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  user.displayName,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),
                const SizedBox(height: 8),
                // Nhãn hiển thị thành phố cư trú
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.home, size: 16, color: Colors.teal),
                      const SizedBox(width: 6),
                      Text(
                        user.homeCity,
                        style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '"${user.bio}"',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 24),

                // Khu vực Thống kê du lịch (tổng chuyến đi & tổng kỷ niệm ảnh)
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Chuyến đi',
                        '${tripProvider.trips.length}',
                        Icons.flight_takeoff,
                        Colors.teal,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildStatCard(
                        'Kỷ niệm ảnh',
                        '${tripProvider.allMemories.length}',
                        Icons.photo_camera_back,
                        Colors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Thẻ chứa các tùy chọn: Chỉnh sửa thông tin cá nhân và Đăng xuất
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.edit_outlined, color: Colors.teal),
                        title: const Text('Chỉnh sửa thông tin cá nhân'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () => _showEditProfileDialog(user),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.logout, color: Colors.redAccent),
                        title: const Text('Đăng xuất tài khoản', style: TextStyle(color: Colors.redAccent)),
                        onTap: () async {
                          await _authService.signOut();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Đã đăng xuất tài khoản')),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Tạo thẻ thống kê nhỏ hiển thị biểu tượng, số liệu và nhãn mô tả.
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
