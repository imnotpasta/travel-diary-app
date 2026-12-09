import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../main_navigation_screen.dart';
import 'register_screen.dart';

/// Màn hình đăng nhập tài khoản du khách bằng email và mật khẩu qua Firebase Auth.
/// Sử dụng StatefulWidget để quản lý Form, TextEditingController, trạng thái tải và ẩn/hiện mật khẩu.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

/// State của [LoginScreen], xử lý nhập liệu, kiểm tra hợp lệ (validation) và gọi [AuthService].
class _LoginScreenState extends State<LoginScreen> {
  // Khóa toàn cục để kích hoạt kiểm tra hợp lệ (validate) cho tất cả các trường trong Form
  final _formKey = GlobalKey<FormState>();
  // Controller quản lý nội dung ô nhập email
  final _emailCtrl = TextEditingController();
  // Controller quản lý nội dung ô nhập mật khẩu
  final _passwordCtrl = TextEditingController();
  // Dịch vụ xác thực Firebase Auth
  final _authService = AuthService();
  // Cờ đánh dấu đang xử lý đăng nhập để vô hiệu hóa nút và hiện vòng xoay tải
  bool _isLoading = false;
  // Cờ điều khiển ẩn/hiện ký tự mật khẩu
  bool _obscurePassword = true;

  /// Giải phóng bộ nhớ của các TextEditingController khi màn hình bị hủy.
  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  /// Xác thực biểu mẫu và thực hiện đăng nhập với email, mật khẩu thông qua [AuthService].
  Future<void> _handleLogin() async {
    // Dừng lại nếu dữ liệu nhập chưa đạt yêu cầu validation
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      await _authService.signInWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đăng nhập Firebase Auth thành công!'), backgroundColor: Colors.teal),
        );
        // Nếu màn hình này được mở đè lên màn hình trước đó thì quay về màn hình gốc, ngược lại thay thế bằng MainNavigationScreen
        if (Navigator.canPop(context)) {
          Navigator.popUntil(context, (route) => route.isFirst);
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
          );
        }
      }
    } catch (e) {
      // Hiển thị thông báo lỗi nếu đăng nhập thất bại
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi đăng nhập: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      // Tắt trạng thái đang tải sau khi hoàn tất
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Xây dựng giao diện màn hình đăng nhập gồm biểu tượng, tiêu đề, Form nhập liệu và nút điều hướng.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng nhập Du khách')),
      body: Center(
        // SingleChildScrollView giúp cuộn nội dung khi bàn phím ảo xuất hiện trên màn hình nhỏ
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Phần đầu trang: biểu tượng máy bay và tiêu đề ứng dụng
                const Icon(Icons.flight_takeoff, size: 64, color: Colors.teal),
                const SizedBox(height: 12),
                const Text(
                  'Travel Diary & Memories',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Đăng nhập để đồng bộ kỷ niệm thời gian thực',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 32),

                // Ô nhập Email kèm kiểm tra định dạng hợp lệ (validation)
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email tài khoản',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Vui lòng nhập email';
                    if (!val.contains('@')) return 'Email không hợp lệ';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Ô nhập Mật khẩu có nút bật/tắt ẩn ký tự và kiểm tra độ dài tối thiểu
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.length < 6) return 'Mật khẩu tối thiểu 6 ký tự';
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Nút xác nhận đăng nhập, hiển thị vòng xoay khi đang xử lý
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Đăng nhập'),
                ),
                const SizedBox(height: 16),

                // Nút chuyển sang màn hình Đăng ký (thay thế màn hình hiện tại trong stack điều hướng)
                TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const RegisterScreen()),
                    );
                  },
                  child: const Text('Chưa có tài khoản? Đăng ký ngay'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
