import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/user_model.dart';
import 'providers/theme_provider.dart';
import 'providers/trip_provider.dart';
import 'services/auth_service.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/trips/trip_form_screen.dart';
import 'screens/trips/album_grid_screen.dart';
import 'screens/weather/weather_screen.dart';
import 'utils/app_theme.dart';

void main() async {
  // Đảm bảo Flutter binding sẵn sàng trước khi gọi plugin bất đồng bộ (SharedPreferences)
  WidgetsFlutterBinding.ensureInitialized();
  // Đọc phiên đăng nhập đã lưu cục bộ (nếu chưa đăng nhập sẽ trả về null)
  await AuthService().init();

  runApp(
    // MultiProvider chia sẻ ThemeProvider (Sáng/Tối) và TripProvider (SQLite) cho toàn ứng dụng
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => TripProvider()),
      ],
      child: const TravelDiaryApp(),
    ),
  );
}

class TravelDiaryApp extends StatelessWidget {
  const TravelDiaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Lắng nghe thay đổi ThemeMode để tự động vẽ lại giao diện Sáng / Tối
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      title: 'Travel Diary & Memories',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      // AuthGate: lắng nghe luồng authStateChanges để tự động chuyển giữa Login và Màn hình chính
      home: StreamBuilder<AppUser?>(
        stream: AuthService().authStateChanges,
        initialData: AuthService().currentUser,
        builder: (context, snapshot) {
          // Chưa đăng nhập -> đưa thẳng vào màn hình Đăng nhập
          if (snapshot.data == null) {
            return const LoginScreen();
          }
          // Đã đăng nhập -> vào màn hình chính 5 tab
          return const MainNavigationScreen();
        },
      ),
      // Bổ sung Named Routes đáp ứng chuẩn: Navigator.push & Navigator.pushNamed
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/new-trip': (context) => const TripFormScreen(),
        '/album': (context) => const AlbumGridScreen(),
        '/weather': (context) => const WeatherScreen(),
      },
    );
  }
}
