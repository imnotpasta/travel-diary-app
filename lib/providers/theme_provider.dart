import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider quản lý trạng thái giao diện (Sáng / Tối / Theo hệ thống) cho toàn ứng dụng.
/// Sử dụng [ChangeNotifier] để thông báo UI cập nhật ngay khi người dùng đổi theme
/// và lưu lựa chọn bền vững vào [SharedPreferences].
class ThemeProvider extends ChangeNotifier {
  /// Khóa lưu trữ chế độ theme trong SharedPreferences.
  static const _themePrefKey = 'user_theme_mode';

  /// Chế độ giao diện hiện tại (mặc định theo cài đặt hệ thống).
  ThemeMode _themeMode = ThemeMode.system;

  /// Getter trả về chế độ giao diện hiện tại.
  ThemeMode get themeMode => _themeMode;

  /// Kiểm tra nhanh xem ứng dụng có đang ở chế độ tối (Dark Mode) hay không.
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  /// Khởi tạo [ThemeProvider] và tự động tải cấu hình giao diện đã lưu trước đó.
  ThemeProvider() {
    _loadThemeFromPrefs();
  }

  /// Đọc chế độ giao diện đã lưu từ [SharedPreferences] và cập nhật UI.
  Future<void> _loadThemeFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString(_themePrefKey);
    if (savedMode == 'dark') {
      _themeMode = ThemeMode.dark;
    } else if (savedMode == 'light') {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.system;
    }
    // Thông báo các widget đang lắng nghe (ví dụ MaterialApp) rebuild với theme mới
    notifyListeners();
  }

  /// Bật hoặc tắt nhanh chế độ tối dựa trên cờ [isDark] và lưu lại vào bộ nhớ máy.
  Future<void> toggleTheme(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    // Cập nhật UI ngay lập tức trước khi ghi xuống SharedPreferences
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themePrefKey, isDark ? 'dark' : 'light');
  }

  /// Thiết lập chế độ giao diện cụ thể ([ThemeMode.light], [ThemeMode.dark], hoặc [ThemeMode.system]).
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (mode == ThemeMode.dark) {
      await prefs.setString(_themePrefKey, 'dark');
    } else if (mode == ThemeMode.light) {
      await prefs.setString(_themePrefKey, 'light');
    } else {
      await prefs.setString(_themePrefKey, 'system');
    }
  }
}

