/// Model đại diện cho một chuyến đi du lịch trong nhật ký của người dùng.
class Trip {
  /// Khóa chính tự tăng trong SQLite (null khi tạo mới chưa lưu DB).
  final int? id;

  /// Mã định danh người dùng sở hữu chuyến đi (dùng để phân tách dữ liệu theo tài khoản).
  final String userId;

  /// Tên hoặc tiêu đề chuyến đi.
  final String title;

  /// Điểm đến chính của chuyến đi.
  final String destination;

  /// Ngày bắt đầu chuyến đi.
  final DateTime startDate;

  /// Ngân sách dự kiến cho chuyến đi (VNĐ).
  final double budget;

  /// Ghi chú lịch trình chi tiết của chuyến đi.
  final String itinerary;

  /// Đường dẫn ảnh bìa chuyến đi (có thể null nếu chưa chọn ảnh).
  final String? coverImage;

  /// Thời điểm tạo bản ghi chuyến đi.
  final DateTime createdAt;

  /// Khởi tạo đối tượng [Trip]; tự động gán [createdAt] là thời điểm hiện tại nếu không truyền.
  Trip({
    this.id,
    this.userId = 'traveller_demo_99',
    required this.title,
    required this.destination,
    required this.startDate,
    required this.budget,
    required this.itinerary,
    this.coverImage,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Chuyển đổi đối tượng [Trip] sang [Map] với tên cột snake_case cho SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'destination': destination,
      // Lưu ngày khởi hành và ngày tạo dưới dạng chuỗi ISO-8601
      'start_date': startDate.toIso8601String(),
      'budget': budget,
      'itinerary': itinerary,
      'cover_image': coverImage,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Tạo đối tượng [Trip] từ bản ghi [Map] đọc ra từ SQLite.
  factory Trip.fromMap(Map<String, dynamic> map) {
    return Trip(
      id: map['id'] as int?,
      // Mặc định gán user demo nếu bản ghi cũ chưa có cột user_id
      userId: map['user_id'] as String? ?? 'traveller_demo_99',
      title: map['title'] as String? ?? '',
      destination: map['destination'] as String? ?? '',
      startDate: DateTime.tryParse(map['start_date'] as String? ?? '') ?? DateTime.now(),
      // Ép kiểu qua num để xử lý cả int và double từ SQLite
      budget: (map['budget'] as num?)?.toDouble() ?? 0.0,
      itinerary: map['itinerary'] as String? ?? '',
      coverImage: map['cover_image'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  /// Tạo bản sao [Trip] mới với các thuộc tính được cập nhật tùy chọn.
  Trip copyWith({
    int? id,
    String? userId,
    String? title,
    String? destination,
    DateTime? startDate,
    double? budget,
    String? itinerary,
    String? coverImage,
    DateTime? createdAt,
  }) {
    return Trip(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      budget: budget ?? this.budget,
      itinerary: itinerary ?? this.itinerary,
      coverImage: coverImage ?? this.coverImage,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
