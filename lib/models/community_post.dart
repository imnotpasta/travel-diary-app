/// Model đại diện cho một bình luận trong bài viết cộng đồng.
class PostComment {
  /// Mã định danh duy nhất của bình luận.
  final String id;

  /// Tên hiển thị của tác giả bình luận.
  final String authorName;

  /// Đường dẫn URL hoặc Base64 ảnh đại diện của tác giả.
  final String authorAvatar;

  /// Nội dung văn bản của bình luận.
  final String text;

  /// Thời điểm bình luận được tạo.
  final DateTime createdAt;

  /// Khởi tạo đối tượng [PostComment] với các thông tin bắt buộc.
  PostComment({
    required this.id,
    required this.authorName,
    required this.authorAvatar,
    required this.text,
    required this.createdAt,
  });

  /// Chuyển đổi đối tượng [PostComment] sang [Map] để lưu trữ JSON/Firestore.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'authorName': authorName,
      'authorAvatar': authorAvatar,
      'text': text,
      // Chuyển DateTime sang chuỗi chuẩn ISO-8601 để đồng bộ dữ liệu
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Tạo đối tượng [PostComment] từ [Map] dữ liệu JSON/Firestore.
  factory PostComment.fromMap(Map<String, dynamic> map) {
    return PostComment(
      id: map['id'] as String? ?? '',
      authorName: map['authorName'] as String? ?? 'Du khách ẩn danh',
      authorAvatar: map['authorAvatar'] as String? ?? '',
      text: map['text'] as String? ?? '',
      // Parse chuỗi ISO-8601 về DateTime, fallback về thời điểm hiện tại nếu lỗi
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// Model đại diện cho một bài viết chia sẻ trải nghiệm du lịch trên cộng đồng.
class CommunityPost {
  /// Mã định danh duy nhất của bài viết.
  final String id;

  /// Mã định danh (UID) của người đăng bài.
  final String authorId;

  /// Tên hiển thị của tác giả bài viết.
  final String authorName;

  /// Ảnh đại diện (URL hoặc Base64) của tác giả.
  final String authorAvatar;

  /// Tiêu đề bài viết.
  final String title;

  /// Địa điểm du lịch được nhắc đến trong bài viết.
  final String destination;

  /// Nội dung chi tiết của bài viết.
  final String content;

  /// Đường dẫn ảnh minh họa bài viết (URL hoặc Base64 Data URI).
  final String imageUrl;

  /// Số lượt thích của bài viết.
  final int likes;

  /// Thời điểm bài viết được đăng tải.
  final DateTime createdAt;

  /// Danh sách các bình luận thuộc bài viết.
  final List<PostComment> comments;

  /// Khởi tạo đối tượng [CommunityPost].
  CommunityPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorAvatar,
    required this.title,
    required this.destination,
    required this.content,
    required this.imageUrl,
    this.likes = 0,
    required this.createdAt,
    this.comments = const [],
  });

  /// Chuyển đổi đối tượng [CommunityPost] sang [Map] để lưu trữ JSON/Firestore.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'authorId': authorId,
      'authorName': authorName,
      'authorAvatar': authorAvatar,
      'title': title,
      'destination': destination,
      'content': content,
      'imageUrl': imageUrl,
      'likes': likes,
      // Lưu thời gian tạo dưới dạng chuỗi ISO-8601
      'createdAt': createdAt.toIso8601String(),
      // Ánh xạ danh sách PostComment sang danh sách Map lồng nhau
      'comments': comments.map((c) => c.toMap()).toList(),
    };
  }

  /// Tạo đối tượng [CommunityPost] từ [Map] dữ liệu JSON/Firestore.
  factory CommunityPost.fromMap(Map<String, dynamic> map) {
    // Chuyển đổi mảng dynamic từ JSON/Firestore thành danh sách PostComment an toàn
    final commentList = (map['comments'] as List<dynamic>? ?? [])
        .map((e) => PostComment.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    return CommunityPost(
      id: map['id'] as String? ?? '',
      authorId: map['authorId'] as String? ?? '',
      authorName: map['authorName'] as String? ?? 'Du khách',
      authorAvatar: map['authorAvatar'] as String? ?? '',
      title: map['title'] as String? ?? '',
      destination: map['destination'] as String? ?? '',
      content: map['content'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      // Ép kiểu num trước khi toInt() để tránh lỗi khi JSON trả về double
      likes: (map['likes'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      comments: commentList,
    );
  }

  /// Tạo bản sao [CommunityPost] mới với các thuộc tính được cập nhật tùy chọn.
  CommunityPost copyWith({
    String? id,
    String? authorId,
    String? authorName,
    String? authorAvatar,
    String? title,
    String? destination,
    String? content,
    String? imageUrl,
    int? likes,
    DateTime? createdAt,
    List<PostComment>? comments,
  }) {
    return CommunityPost(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorAvatar: authorAvatar ?? this.authorAvatar,
      title: title ?? this.title,
      destination: destination ?? this.destination,
      content: content ?? this.content,
      imageUrl: imageUrl ?? this.imageUrl,
      likes: likes ?? this.likes,
      createdAt: createdAt ?? this.createdAt,
      comments: comments ?? this.comments,
    );
  }
}

