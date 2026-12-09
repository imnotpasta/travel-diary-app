import 'dart:async';
import 'package:flutter/material.dart';
import '../models/trip.dart';
import '../models/memory.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';

/// Provider quản lý danh sách chuyến đi ([Trip]) và kỷ niệm ([TripMemory]) từ SQLite.
/// Sử dụng [ChangeNotifier] để đồng bộ trạng thái dữ liệu theo tài khoản đăng nhập hiện tại.
class TripProvider extends ChangeNotifier {
  /// Instance singleton thao tác trực tiếp với cơ sở dữ liệu SQLite.
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Service theo dõi trạng thái đăng nhập người dùng.
  final AuthService _authService = AuthService();

  /// Subscription lắng nghe thay đổi tài khoản để tự động tải lại dữ liệu của user mới.
  StreamSubscription? _authSubscription;

  /// UID của người dùng hiện tại (dùng để lọc chuyến đi/kỷ niệm theo tài khoản).
  String? _currentUserId;

  /// Danh sách chuyến đi đang hiển thị trên UI.
  List<Trip> _trips = [];

  /// Toàn bộ kỷ niệm thuộc người dùng hiện tại.
  List<TripMemory> _allMemories = [];

  /// Cờ báo hiệu đang tải dữ liệu từ SQLite.
  bool _isLoading = false;

  /// Từ khóa tìm kiếm chuyến đi hiện tại.
  String _searchQuery = '';

  /// Getter trả về danh sách chuyến đi.
  List<Trip> get trips => _trips;

  /// Getter trả về toàn bộ danh sách kỷ niệm.
  List<TripMemory> get allMemories => _allMemories;

  /// Getter cho biết trạng thái đang tải dữ liệu.
  bool get isLoading => _isLoading;

  /// Getter trả về từ khóa tìm kiếm hiện tại.
  String get searchQuery => _searchQuery;

  /// Khởi tạo [TripProvider], lắng nghe luồng xác thực và tải dữ liệu ban đầu.
  TripProvider() {
    _currentUserId = _authService.currentUser?.uid ?? 'traveller_demo_99';
    // Khi người dùng đăng nhập / đăng xuất / đổi tài khoản, tự động reload dữ liệu SQLite
    _authSubscription = _authService.authStateChanges.listen((user) {
      final newUid = user?.uid ?? 'traveller_demo_99';
      if (_currentUserId != newUid) {
        _currentUserId = newUid;
        loadTrips();
        loadAllMemories();
      }
    });

    loadTrips();
    loadAllMemories();
  }

  /// Tải danh sách chuyến đi của người dùng hiện tại (có hỗ trợ lọc theo [_searchQuery]).
  Future<void> loadTrips() async {
    _isLoading = true;
    notifyListeners();
    try {
      final uid = _currentUserId ?? _authService.currentUser?.uid ?? 'traveller_demo_99';
      if (_searchQuery.trim().isEmpty) {
        _trips = await _dbHelper.getAllTrips(userId: uid);
      } else {
        _trips = await _dbHelper.searchTrips(_searchQuery, userId: uid);
      }
    } catch (e) {
      debugPrint('Error loading trips: $e');
    } finally {
      _isLoading = false;
      // Luôn thông báo UI kết thúc trạng thái loading dù thành công hay lỗi
      notifyListeners();
    }
  }

  /// Cập nhật từ khóa tìm kiếm [query] và tải lại danh sách chuyến đi tương ứng.
  Future<void> searchTrips(String query) async {
    _searchQuery = query;
    await loadTrips();
  }

  // ==================== CRUD CHUYẾN ĐI (SQLITE) ====================

  /// Thêm mới một chuyến đi vào SQLite và trả về ID vừa tạo.
  Future<int> addTrip(Trip trip) async {
    // Gắn user_id hiện tại để phân tách dữ liệu riêng cho từng tài khoản
    final uid = _currentUserId ?? _authService.currentUser?.uid ?? 'traveller_demo_99';
    final tripToInsert = trip.copyWith(userId: uid);
    final id = await _dbHelper.insertTrip(tripToInsert);
    await loadTrips(); // Tải lại danh sách và gọi notifyListeners() cập nhật UI
    return id;
  }

  /// Cập nhật thông tin chuyến đi đã có trong SQLite và làm mới danh sách.
  Future<void> updateTrip(Trip trip) async {
    await _dbHelper.updateTrip(trip);
    await loadTrips();
  }

  /// Xóa chuyến đi theo [id] khỏi SQLite, đồng thời làm mới danh sách chuyến đi và kỷ niệm.
  Future<void> deleteTrip(int id) async {
    await _dbHelper.deleteTrip(id);
    await loadTrips();
    await loadAllMemories();
  }

  // --- Quản lý kỷ niệm & album ảnh ---

  /// Tải toàn bộ kỷ niệm thuộc tài khoản hiện tại từ SQLite.
  Future<void> loadAllMemories() async {
    try {
      final uid = _currentUserId ?? _authService.currentUser?.uid ?? 'traveller_demo_99';
      _allMemories = await _dbHelper.getAllMemories(userId: uid);
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading memories: $e');
    }
  }

  /// Lấy danh sách kỷ niệm riêng của một chuyến đi cụ thể theo [tripId].
  Future<List<TripMemory>> getMemoriesForTrip(int tripId) async {
    return await _dbHelper.getMemoriesByTripId(tripId);
  }

  /// Lưu một kỷ niệm mới vào SQLite và cập nhật danh sách [_allMemories].
  Future<void> addMemory(TripMemory memory) async {
    await _dbHelper.insertMemory(memory);
    await loadAllMemories();
  }

  /// Xóa kỷ niệm theo [id] khỏi SQLite và cập nhật danh sách [_allMemories].
  Future<void> deleteMemory(int id) async {
    await _dbHelper.deleteMemory(id);
    await loadAllMemories();
  }

  @override
  /// Hủy đăng ký lắng nghe stream xác thực khi [TripProvider] bị giải phóng.
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
