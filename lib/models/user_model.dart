/// Model đại diện cho thông tin hồ sơ người dùng trong ứng dụng.
class AppUser {
  /// Mã định danh duy nhất (UID) của tài khoản người dùng.
  final String uid;

  /// Địa chỉ email đăng nhập của người dùng.
  final String email;

  /// Tên hiển thị của người dùng.
  final String displayName;

  /// Đường dẫn ảnh đại diện (URL hoặc Base64, có thể null).
  final String? photoUrl;

  /// Tiểu sử / mô tả ngắn về sở thích du lịch của người dùng.
  final String bio;

  /// Thành phố quê hương hoặc nơi sinh sống hiện tại.
  final String homeCity;

  /// Ngày tham gia ứng dụng.
  final DateTime joinedAt;

  /// Khởi tạo đối tượng [AppUser] với các giá trị mặc định cho bio, homeCity và joinedAt.
  AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.bio = 'Đam mê xê dịch & khám phá những vùng đất mới!',
    this.homeCity = 'Hà Nội',
    DateTime? joinedAt,
  }) : joinedAt = joinedAt ?? DateTime.now();

  /// Chuyển đổi đối tượng [AppUser] sang [Map] để lưu trữ JSON/Firestore/SharedPreferences.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'bio': bio,
      'homeCity': homeCity,
      // Lưu thời điểm tham gia dưới dạng chuỗi ISO-8601
      'joinedAt': joinedAt.toIso8601String(),
    };
  }

  /// Tạo đối tượng [AppUser] từ [Map] dữ liệu JSON/Firestore.
  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: map['uid'] as String? ?? '',
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String? ?? 'Du khách',
      photoUrl: map['photoUrl'] as String?,
      bio: map['bio'] as String? ?? 'Đam mê xê dịch & khám phá những vùng đất mới!',
      homeCity: map['homeCity'] as String? ?? 'Hà Nội',
      // Parse chuỗi ISO-8601 về DateTime, fallback về hiện tại nếu thiếu hoặc lỗi
      joinedAt: DateTime.tryParse(map['joinedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  /// Tạo bản sao [AppUser] mới với các trường thông tin được cập nhật tùy chọn.
  AppUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    String? bio,
    String? homeCity,
    DateTime? joinedAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      homeCity: homeCity ?? this.homeCity,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }
}

