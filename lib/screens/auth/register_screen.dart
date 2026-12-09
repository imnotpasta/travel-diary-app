import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../main_navigation_screen.dart';
import 'login_screen.dart';

/// Màn hình đăng ký tài khoản du khách mới trên Firebase Auth.
/// Sử dụng StatefulWidget để quản lý Form, các TextEditingController và trạng thái tải.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

/// State của [RegisterScreen], xử lý kiểm tra dữ liệu đầu vào và tạo tài khoản qua [AuthService].
class _RegisterScreenState extends State<RegisterScreen> {
  // Khóa toàn cục của Form phục vụ kiểm tra hợp lệ (validation)
  final _formKey = GlobalKey<FormState>();
  // Controller quản lý ô nhập họ tên hiển thị
  final _nameCtrl = TextEditingController();
  // Controller quản lý ô nhập email
  final _emailCtrl = TextEditingController();
  // Controller quản lý ô nhập thành phố cư trú (mặc định là 'Hà Nội')
  final _cityCtrl = TextEditingController(text: 'Hà Nội');
  // Controller quản lý ô nhập mật khẩu
  final _passwordCtrl = TextEditingController();
  // Dịch vụ xác thực Firebase Auth
  final _authService = AuthService();
  // Cờ đánh dấu đang gửi yêu cầu đăng ký
  bool _isLoading = false;
  // Cờ điều khiển ẩn/hiện mật khẩu
  bool _obscurePassword = true;

  /// Giải phóng tất cả TextEditingController để tránh rò rỉ bộ nhớ.
  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _cityCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  /// Kiểm tra hợp lệ Form và gọi [AuthService.createUserWithEmailAndPassword] để đăng ký tài khoản mới.
  Future<void> _handleRegister() async {
    // Ngừng xử lý nếu có trường nhập không hợp lệ
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      await _authService.createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
        displayName: _nameCtrl.text.trim(),
        homeCity: _cityCtrl.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đăng ký tài khoản du khách thành công!'),
            backgroundColor: Colors.teal,
          ),
        );
        // Quay về màn hình đầu tiên nếu có thể pop, ngược lại chuyển hẳn sang MainNavigationScreen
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
      // Thông báo lỗi khi tạo tài khoản thất bại
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi đăng ký: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Xây dựng giao diện đăng ký gồm tiêu đề, Form các thông tin cá nhân và nút điều hướng sang đăng nhập.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký Tài khoản mới')),
      body: Center(
        // SingleChildScrollView tránh tràn màn hình khi mở bàn phím
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Phần đầu trang: biểu tượng thêm người dùng và lời chào
                const Icon(Icons.person_add_alt_1, size: 60, color: Colors.teal),
                const SizedBox(height: 12),
                const Text(
                  'Gia nhập Cộng đồng Du lịch',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),

                // Ô nhập Họ và tên (bắt buộc không được để trống)
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Họ và tên du khách',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Vui lòng nhập họ tên' : null,
                ),
                const SizedBox(height: 14),

                // Ô nhập Thành phố của bạn (không bắt buộc validation)
                TextFormField(
                  controller: _cityCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Thành phố của bạn',
                    prefixIcon: Icon(Icons.location_city),
                  ),
                ),
                const SizedBox(height: 14),

                // Ô nhập Email kèm kiểm tra định dạng chứa ký tự '@'
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Vui lòng nhập email';
                    if (!val.contains('@')) return 'Email không hợp lệ';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // Ô nhập Mật khẩu có nút ẩn/hiện và kiểm tra tối thiểu 6 ký tự
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu (tối thiểu 6 ký tự)',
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

                // Nút hoàn tất đăng ký, hiển thị loading khi đang xử lý
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleRegister,
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Hoàn tất Đăng ký'),
                ),
                const SizedBox(height: 14),

                // Nút chuyển sang màn hình Đăng nhập nếu người dùng đã có tài khoản
                TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                  child: const Text('Đã có tài khoản? Đăng nhập'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
