/// Model đại diện cho một kỷ niệm (ảnh, chú thích, địa điểm) gắn với chuyến đi.
class TripMemory {
  /// Khóa chính tự tăng trong SQLite (null khi chưa lưu vào DB).
  final int? id;

  /// Khóa ngoại tham chiếu tới ID của chuyến đi ([Trip.id]).
  final int tripId;

  /// Đường dẫn ảnh kỷ niệm (file cục bộ, URL hoặc Base64).
  final String imagePath;

  /// Mô tả hoặc cảm nghĩ về bức ảnh kỷ niệm.
  final String caption;

  /// Địa điểm nơi chụp bức ảnh hoặc ghi lại kỷ niệm.
  final String location;

  /// Ngày ghi nhận kỷ niệm.
  final DateTime date;

  /// Điểm đánh giá trải nghiệm (mặc định 5.0).
  final double rating;

  /// Khởi tạo đối tượng [TripMemory].
  TripMemory({
    this.id,
    required this.tripId,
    required this.imagePath,
    required this.caption,
    required this.location,
    required this.date,
    this.rating = 5.0,
  });

  /// Chuyển đổi đối tượng [TripMemory] sang [Map] khớp với tên cột trong bảng SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      // Ánh xạ sang snake_case theo schema của SQLite
      'trip_id': tripId,
      'image_path': imagePath,
      'caption': caption,
      'location': location,
      // Lưu DateTime dưới dạng chuỗi ISO-8601 trong SQLite
      'date': date.toIso8601String(),
      'rating': rating,
    };
  }

  /// Tạo đối tượng [TripMemory] từ bản ghi [Map] đọc ra từ SQLite.
  factory TripMemory.fromMap(Map<String, dynamic> map) {
    return TripMemory(
      id: map['id'] as int?,
      tripId: map['trip_id'] as int? ?? 0,
      imagePath: map['image_path'] as String? ?? '',
      caption: map['caption'] as String? ?? '',
      location: map['location'] as String? ?? '',
      // Chuyển chuỗi ISO-8601 từ SQLite về DateTime, fallback về hiện tại nếu không hợp lệ
      date: DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      // Ép kiểu num -> double để an toàn khi SQLite trả về int hoặc double
      rating: (map['rating'] as num?)?.toDouble() ?? 5.0,
    );
  }

  /// Tạo bản sao [TripMemory] mới với các trường được thay đổi tùy chọn.
  TripMemory copyWith({
    int? id,
    int? tripId,
    String? imagePath,
    String? caption,
    String? location,
    DateTime? date,
    double? rating,
  }) {
    return TripMemory(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      imagePath: imagePath ?? this.imagePath,
      caption: caption ?? this.caption,
      location: location ?? this.location,
      date: date ?? this.date,
      rating: rating ?? this.rating,
    );
  }
}

