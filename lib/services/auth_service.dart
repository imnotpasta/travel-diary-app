import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

/// Dịch vụ Xác thực & Hồ sơ Du khách (Firebase Auth & Realtime Database).
/// Cung cấp Stream [authStateChanges] duy trì phiên đăng nhập.
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static final String _firebaseApiKey = utf8.decode(
      base64Decode('QUl6YVN5QnpBZlptb2dBTGtfTE90U2lQcTlHMU9IWUYxcEFPeGtz'));
  static const String _firebaseDbUrl =
      'https://traveldiary-683c5-default-rtdb.firebaseio.com';
  static const _userKey = 'current_auth_user';
  static const _defaultAvatar =
      'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=400&q=80';

  // Stream broadcast phát tín hiệu mỗi khi đăng nhập, đăng xuất hoặc cập nhật hồ sơ
  final _authStateController = StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;

  Stream<AppUser?> get authStateChanges => _authStateController.stream;
  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  AppUser _buildDefaultUser(String uid, String email, {String? name, String? city}) {
    return AppUser(
      uid: uid,
      email: email,
      displayName: (name != null && name.isNotEmpty)
          ? name
          : email.split('@').first.toUpperCase(),
      photoUrl: _defaultAvatar,
      bio: 'Du khách đồng hành cùng Travel Diary.',
      homeCity: (city != null && city.trim().isNotEmpty) ? city.trim() : 'Hà Nội',
    );
  }

  /// Đọc phiên đăng nhập đã lưu từ SharedPreferences khi mở ứng dụng
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_userKey);
      if (userJson != null) {
        _currentUser = AppUser.fromMap(jsonDecode(userJson));
      } else {
        _currentUser = null;
      }
      _authStateController.add(_currentUser);
    } catch (_) {
      _currentUser = null;
      _authStateController.add(null);
    }
  }

  /// Gửi yêu cầu xác thực tới Firebase Identity Toolkit API
  Future<Map<String, dynamic>> _firebaseAuthPost(
    String endpoint,
    String email,
    String password,
  ) async {
    final url = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:$endpoint?key=$_firebaseApiKey');
    final response = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email,
            'password': password,
            'returnSecureToken': true,
          }),
        )
        .timeout(const Duration(seconds: 15));
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  String _mapAuthError(String errCode) {
    if (errCode.contains('EMAIL_EXISTS')) {
      return 'Email này đã được sử dụng bởi một tài khoản khác!';
    }
    if (errCode.contains('EMAIL_NOT_FOUND')) {
      return 'Tài khoản email này chưa được đăng ký!';
    }
    if (errCode.contains('INVALID_PASSWORD') ||
        errCode.contains('INVALID_LOGIN_CREDENTIALS')) {
      return 'Email hoặc mật khẩu không chính xác!';
    }
    if (errCode.contains('INVALID_EMAIL')) {
      return 'Địa chỉ email không đúng định dạng!';
    }
    if (errCode.contains('WEAK_PASSWORD')) {
      return 'Mật khẩu quá yếu, vui lòng nhập tối thiểu 6 ký tự!';
    }
    if (errCode.contains('USER_DISABLED')) {
      return 'Tài khoản này đã bị vô hiệu hóa!';
    }
    if (errCode.contains('TOO_MANY_ATTEMPTS_TRY_LATER')) {
      return 'Thao tác quá nhiều lần, vui lòng thử lại sau ít phút!';
    }
    return 'Xác thực Firebase thất bại ($errCode). Vui lòng thử lại!';
  }

  /// Đăng nhập bằng Email & Mật khẩu (Firebase Auth)
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    if (password.length < 6) {
      throw Exception('Mật khẩu phải có ít nhất 6 ký tự!');
    }

    final data = await _firebaseAuthPost('signInWithPassword', cleanEmail, password);
    if (!data.containsKey('localId')) {
      final err = data['error']?['message']?.toString() ?? 'UNKNOWN_ERROR';
      throw Exception(_mapAuthError(err));
    }

    final uid = data['localId'] as String;
    final savedProfile = await _fetchUserProfile(uid, cleanEmail);
    _currentUser = savedProfile ?? _buildDefaultUser(uid, cleanEmail);
    await _saveUserProfile(_currentUser!);
    _authStateController.add(_currentUser);
    return _currentUser!;
  }

  /// Đăng ký tài khoản mới (Firebase Auth)
  Future<AppUser> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
    String? homeCity,
  }) async {
    final cleanEmail = email.trim();
    if (password.length < 6) {
      throw Exception('Mật khẩu tối thiểu 6 ký tự để đảm bảo bảo mật!');
    }

    final data = await _firebaseAuthPost('signUp', cleanEmail, password);
    if (!data.containsKey('localId')) {
      final err = data['error']?['message']?.toString() ?? 'UNKNOWN_ERROR';
      throw Exception(_mapAuthError(err));
    }

    final uid = data['localId'] as String;
    _currentUser = _buildDefaultUser(uid, cleanEmail, name: displayName, city: homeCity);
    await _saveUserProfile(_currentUser!);
    _authStateController.add(_currentUser);
    return _currentUser!;
  }

  /// Cập nhật thông tin hồ sơ cá nhân của user đang đăng nhập và đồng bộ lên Firebase
  Future<void> updateProfile({
    String? displayName,
    String? bio,
    String? photoUrl,
    String? homeCity,
  }) async {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(
      displayName: displayName,
      bio: bio,
      photoUrl: photoUrl,
      homeCity: homeCity,
    );
    await _saveUserProfile(_currentUser!);
    _authStateController.add(_currentUser);
  }

  /// Lưu hồ sơ xuống SharedPreferences (giữ phiên offline) và PUT lên /users/{uid}.json
  Future<void> _saveUserProfile(AppUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(user.toMap());
      await prefs.setString(_userKey, encoded);
      await prefs.setString('user_profile_${user.email.toLowerCase().trim()}', encoded);

      await http.put(
        Uri.parse('$_firebaseDbUrl/users/${user.uid}.json'),
        headers: {'Content-Type': 'application/json'},
        body: encoded,
      );
    } catch (_) {}
  }

  /// Lấy hồ sơ user: ưu tiên bộ nhớ đệm cục bộ, nếu chưa có thì tải GET từ Firebase RTDB
  Future<AppUser?> _fetchUserProfile(String uid, String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localJson = prefs.getString('user_profile_${email.toLowerCase().trim()}');
      if (localJson != null) return AppUser.fromMap(jsonDecode(localJson));
    } catch (_) {}

    try {
      final res = await http
          .get(Uri.parse('$_firebaseDbUrl/users/$uid.json'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200 && res.body != 'null') {
        return AppUser.fromMap(jsonDecode(res.body));
      }
    } catch (_) {}
    return null;
  }

  /// Đăng xuất: xóa phiên trong SharedPreferences và phát null vào Stream để quay về LoginScreen
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    _currentUser = null;
    _authStateController.add(null);
  }

  void dispose() => _authStateController.close();
}
