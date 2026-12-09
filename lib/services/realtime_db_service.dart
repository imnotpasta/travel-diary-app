import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/community_post.dart';

/// Dịch vụ Cộng đồng Thời gian thực (Firebase Realtime Database).
/// Dùng StreamBuilder kết hợp hàm generator `async*` và toán tử `yield`.
class RealtimeDbService {
  static final RealtimeDbService _instance = RealtimeDbService._internal();
  factory RealtimeDbService() => _instance;
  RealtimeDbService._internal() {
    _loadInitialPosts();
  }

  static const String _firebaseDbUrl =
      'https://traveldiary-683c5-default-rtdb.firebaseio.com';
  static const _postsKey = 'realtime_community_posts';

  final _postsController = StreamController<List<CommunityPost>>.broadcast();
  List<CommunityPost> _posts = [];

  List<CommunityPost> get currentPosts => List.unmodifiable(_posts);

  Future<void> _loadInitialPosts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedJson = prefs.getString(_postsKey);
      if (savedJson != null) {
        final decoded = jsonDecode(savedJson) as List<dynamic>;
        _posts = decoded
            .map((e) => CommunityPost.fromMap(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        _posts = [];
      }
    } catch (_) {
      _posts = [];
    }
    _postsController.add(_posts);
    await syncFromFirebase();
  }

  /// Đồng bộ bài viết mới nhất từ Firebase Realtime Database
  Future<void> syncFromFirebase() async {
    try {
      final res = await http
          .get(Uri.parse('$_firebaseDbUrl/posts.json'))
          .timeout(const Duration(seconds: 6));

      if (res.statusCode == 200 && res.body != 'null') {
        final decoded = jsonDecode(res.body);
        final cloudPosts = <CommunityPost>[];

        if (decoded is Map) {
          decoded.forEach((key, value) {
            if (value is Map) {
              final map = Map<String, dynamic>.from(value);
              map['id'] ??= key.toString();
              cloudPosts.add(CommunityPost.fromMap(map));
            }
          });
        } else if (decoded is List) {
          for (final item in decoded.whereType<Map>()) {
            cloudPosts.add(CommunityPost.fromMap(Map<String, dynamic>.from(item)));
          }
        }

        if (cloudPosts.isNotEmpty) {
          cloudPosts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          _posts = cloudPosts;
          await _saveLocalAndNotify();
        }
      }
    } catch (_) {}
  }

  /// Luồng danh sách bài viết thời gian thực (async* / yield)
  /// Đẩy ngay danh sách hiện có rồi tự động phát lại mỗi khi có bài mới, like hoặc bình luận
  Stream<List<CommunityPost>> watchPostsStream() async* {
    yield _posts;
    await for (final updated in _postsController.stream) {
      yield updated;
    }
  }

  /// Luồng chi tiết 1 bài viết & bình luận thời gian thực (async* / yield)
  Stream<CommunityPost?> watchPostDetail(String postId) async* {
    yield _posts.where((p) => p.id == postId).firstOrNull;
    await for (final updatedList in _postsController.stream) {
      yield updatedList.where((p) => p.id == postId).firstOrNull;
    }
  }

  /// Đăng bài viết mới: cập nhật danh sách cục bộ ngay lập tức và đồng bộ PUT lên Firebase RTDB
  Future<void> addPost(CommunityPost post) async {
    _posts.insert(0, post);
    await _saveLocalAndNotify();
    await _putFirebase('/posts/${post.id}.json', post.toMap());
  }

  /// Thêm bình luận mới vào bài viết theo postId và đẩy mảng comments lên Firebase RTDB
  Future<void> addComment(String postId, PostComment comment) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;

    final updatedComments = [..._posts[index].comments, comment];
    _posts[index] = _posts[index].copyWith(comments: updatedComments);
    await _saveLocalAndNotify();
    await _putFirebase(
      '/posts/$postId/comments.json',
      updatedComments.map((c) => c.toMap()).toList(),
    );
  }

  /// Tăng lượt thích của bài viết và đồng bộ trường likes lên Firebase RTDB
  Future<void> toggleLike(String postId) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;

    final newLikes = _posts[index].likes + 1;
    _posts[index] = _posts[index].copyWith(likes: newLikes);
    await _saveLocalAndNotify();
    await _putFirebase('/posts/$postId/likes.json', newLikes);
  }

  /// Phát danh sách bài viết mới vào Stream cho StreamBuilder vẽ lại và lưu cache cục bộ
  Future<void> _saveLocalAndNotify() async {
    _postsController.add(_posts);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_postsKey, jsonEncode(_posts.map((p) => p.toMap()).toList()));
    } catch (_) {}
  }

  /// Gửi yêu cầu HTTP PUT ghi đè dữ liệu JSON lên node chỉ định của Firebase RTDB
  Future<void> _putFirebase(String path, Object data) async {
    try {
      await http.put(
        Uri.parse('$_firebaseDbUrl$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );
    } catch (_) {}
  }

  void dispose() => _postsController.close();
}
