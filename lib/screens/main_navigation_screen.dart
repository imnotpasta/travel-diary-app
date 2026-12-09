import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import 'trips/trip_list_screen.dart';
import 'trips/album_grid_screen.dart';
import 'weather/weather_screen.dart';
import 'community/community_screen.dart';
import 'auth/profile_screen.dart';

/// Màn hình điều hướng chính của ứng dụng, quản lý 5 tab chức năng qua thanh điều hướng dưới cùng.
/// Sử dụng StatefulWidget để lưu giữ chỉ số tab hiện tại (`_currentIndex`).
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

/// State của [MainNavigationScreen], giữ trạng thái tab đang chọn và danh sách các màn hình con.
class _MainNavigationScreenState extends State<MainNavigationScreen> {
  // Chỉ số tab đang được chọn (mặc định là 0 - tab Chuyến đi)
  int _currentIndex = 0;

  // Danh sách cố định 5 màn hình tương ứng với 5 mục trên NavigationBar
  final List<Widget> _screens = const [
    TripListScreen(),
    AlbumGridScreen(),
    WeatherScreen(),
    CommunityScreen(),
    ProfileScreen(),
  ];

  // Tiêu đề hiển thị trên AppBar tương ứng với từng tab
  final List<String> _titles = const [
    'Sổ tay Chuyến đi (SQLite)',
    'Lưới Album Responsive',
    'Tra cứu Thời tiết (REST API)',
    'Kỷ niệm Realtime (Stream)',
    'Hồ sơ Du khách (Firebase Auth)',
  ];

  /// Xây dựng giao diện chính gồm AppBar, phần thân IndexedStack và NavigationBar.
  @override
  Widget build(BuildContext context) {
    // Lắng nghe ThemeProvider để cập nhật giao diện khi người dùng đổi Dark/Light Mode
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      // Thanh tiêu đề trên cùng hiển thị tên tab hiện tại và nút chuyển đổi giao diện
      appBar: AppBar(
        title: Text(
          _titles[_currentIndex],
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          // Nút chuyển đổi Dark/Light Theme trên thanh AppBar
          IconButton(
            tooltip: isDark ? 'Chuyển sang Light Theme' : 'Chuyển sang Dark Theme',
            icon: Icon(
              isDark ? Icons.light_mode : Icons.dark_mode,
              color: isDark ? Colors.amber : Colors.indigo,
            ),
            onPressed: () {
              themeProvider.toggleTheme(!isDark);
            },
          ),
        ],
      ),
      // IndexedStack giữ nguyên trạng thái (vị trí cuộn, ô tìm kiếm) của cả 5 tab khi chuyển qua lại
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      // Thanh điều hướng dưới cùng (Material 3 NavigationBar) cho phép chuyển đổi giữa 5 tab
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        // Cập nhật _currentIndex và rebuild để chuyển sang màn hình tương ứng
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Chuyến đi',
          ),
          NavigationDestination(
            icon: Icon(Icons.photo_library_outlined),
            selectedIcon: Icon(Icons.photo_library),
            label: 'Lưới Album',
          ),
          NavigationDestination(
            icon: Icon(Icons.cloud_outlined),
            selectedIcon: Icon(Icons.cloud),
            label: 'Thời tiết',
          ),
          NavigationDestination(
            icon: Icon(Icons.public_outlined),
            selectedIcon: Icon(Icons.public),
            label: 'Cộng đồng',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Hồ sơ',
          ),
        ],
      ),
    );
  }
}
