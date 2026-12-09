import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/memory.dart';
import '../models/trip.dart';

/// Quản lý Cơ sở dữ liệu SQLite cục bộ (Offline) với 2 bảng quan hệ:
/// - trips (Chuyến đi)
/// - trip_memories (Ảnh kỷ niệm, khóa ngoại trip_id ON DELETE CASCADE)
class DatabaseHelper {
  static const _databaseName = 'travel_diary.db';
  static const _databaseVersion = 2;

  static const tableTrips = 'trips';
  static const tableMemories = 'trip_memories';

  // Áp dụng Singleton để toàn ứng dụng chỉ mở 1 kết nối SQLite duy nhất
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // Dùng path_provider lấy thư mục lưu trữ tài liệu của ứng dụng
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, _databaseName);

    return openDatabase(
      path,
      version: _databaseVersion,
      // Bắt buộc bật PRAGMA foreign_keys = ON để ràng buộc ON DELETE CASCADE hoạt động trong SQLite
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE $tableTrips ADD COLUMN user_id TEXT DEFAULT "traveller_demo_99"',
          );
        }
      },
    );
  }

  /// Khởi tạo cấu trúc 2 bảng trống sạch (không chèn dữ liệu mẫu)
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableTrips (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        destination TEXT NOT NULL,
        start_date TEXT NOT NULL,
        budget REAL NOT NULL,
        itinerary TEXT NOT NULL,
        cover_image TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableMemories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trip_id INTEGER NOT NULL,
        image_path TEXT NOT NULL,
        caption TEXT,
        location TEXT,
        date TEXT NOT NULL,
        rating REAL DEFAULT 5.0,
        FOREIGN KEY (trip_id) REFERENCES $tableTrips (id) ON DELETE CASCADE
      )
    ''');
  }

  // ==================== CRUD CHUYẾN ĐI (TRIPS) ====================

  /// Thêm chuyến đi mới vào bảng trips (bỏ id để SQLite tự tăng AUTOINCREMENT)
  Future<int> insertTrip(Trip trip) async {
    final db = await database;
    return db.insert(tableTrips, trip.toMap()..remove('id'));
  }

  /// Lấy toàn bộ chuyến đi của một tài khoản (lọc theo user_id, mới nhất lên đầu)
  Future<List<Trip>> getAllTrips({String? userId}) async {
    final db = await database;
    final maps = await db.query(
      tableTrips,
      where: userId != null ? 'user_id = ?' : null,
      whereArgs: userId != null ? [userId] : null,
      orderBy: 'created_at DESC',
    );
    return maps.map(Trip.fromMap).toList();
  }

  /// Tìm chi tiết 1 chuyến đi theo khóa chính id
  Future<Trip?> getTripById(int id) async {
    final db = await database;
    final maps = await db.query(tableTrips, where: 'id = ?', whereArgs: [id]);
    return maps.isNotEmpty ? Trip.fromMap(maps.first) : null;
  }

  /// Cập nhật thông tin chuyến đi theo id
  Future<int> updateTrip(Trip trip) async {
    final db = await database;
    return db.update(tableTrips, trip.toMap(), where: 'id = ?', whereArgs: [trip.id]);
  }

  /// Xóa chuyến đi theo id (do bật ON DELETE CASCADE nên toàn bộ ảnh kỷ niệm con tự động xóa theo)
  Future<int> deleteTrip(int id) async {
    final db = await database;
    return db.delete(tableTrips, where: 'id = ?', whereArgs: [id]);
  }

  /// Tìm kiếm chuyến đi theo tên hoặc địa điểm bằng toán tử LIKE, kết hợp lọc theo user_id
  Future<List<Trip>> searchTrips(String query, {String? userId}) async {
    final db = await database;
    var where = '(title LIKE ? OR destination LIKE ?)';
    final args = <dynamic>['%$query%', '%$query%'];
    if (userId != null) {
      where += ' AND user_id = ?';
      args.add(userId);
    }
    final maps = await db.query(tableTrips, where: where, whereArgs: args, orderBy: 'created_at DESC');
    return maps.map(Trip.fromMap).toList();
  }

  // ==================== CRUD ẢNH KỶ NIỆM (MEMORIES) ====================

  /// Lưu 1 ảnh kỷ niệm mới gắn với trip_id
  Future<int> insertMemory(TripMemory memory) async {
    final db = await database;
    return db.insert(tableMemories, memory.toMap()..remove('id'));
  }

  /// Lấy danh sách ảnh kỷ niệm thuộc 1 chuyến đi cụ thể
  Future<List<TripMemory>> getMemoriesByTripId(int tripId) async {
    final db = await database;
    final maps = await db.query(
      tableMemories,
      where: 'trip_id = ?',
      whereArgs: [tripId],
      orderBy: 'date DESC',
    );
    return maps.map(TripMemory.fromMap).toList();
  }

  /// Lấy toàn bộ ảnh kỷ niệm của user (JOIN với bảng trips để lọc đúng user_id)
  Future<List<TripMemory>> getAllMemories({String? userId}) async {
    final db = await database;
    final maps = userId != null
        ? await db.rawQuery('''
            SELECT m.* FROM $tableMemories m
            INNER JOIN $tableTrips t ON m.trip_id = t.id
            WHERE t.user_id = ?
            ORDER BY m.date DESC
          ''', [userId])
        : await db.query(tableMemories, orderBy: 'date DESC');
    return maps.map(TripMemory.fromMap).toList();
  }

  /// Cập nhật thông tin ảnh kỷ niệm
  Future<int> updateMemory(TripMemory memory) async {
    final db = await database;
    return db.update(tableMemories, memory.toMap(), where: 'id = ?', whereArgs: [memory.id]);
  }

  /// Xóa 1 ảnh kỷ niệm theo id
  Future<int> deleteMemory(int id) async {
    final db = await database;
    return db.delete(tableMemories, where: 'id = ?', whereArgs: [id]);
  }
}
