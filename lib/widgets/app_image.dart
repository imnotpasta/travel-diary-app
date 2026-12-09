import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Component hiển thị hình ảnh đa năng:
/// 1. URL Web (http / https)
/// 2. Ảnh Base64 Data URI (data:image/...)
/// 3. File cục bộ từ bộ nhớ máy điện thoại (chọn từ Gallery / Camera)
class AppImage extends StatelessWidget {
  /// Đường dẫn ảnh đầu vào (có thể là URL, chuỗi Base64 Data URI hoặc đường dẫn file cục bộ).
  final String imagePath;

  /// Cách căn chỉnh kích thước ảnh trong khung chứa (mặc định [BoxFit.cover]).
  final BoxFit fit;

  /// Chiều rộng mong muốn của ảnh (tùy chọn).
  final double? width;

  /// Chiều cao mong muốn của ảnh (tùy chọn).
  final double? height;

  /// Widget thay thế hiển thị khi ảnh trống hoặc tải thất bại (tùy chọn).
  final Widget? errorWidget;

  /// Khởi tạo widget [AppImage].
  const AppImage({
    super.key,
    required this.imagePath,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.errorWidget,
  });

  @override
  Widget build(BuildContext context) {
    // Trả về khung giữ chỗ ngay nếu đường dẫn ảnh rỗng
    if (imagePath.trim().isEmpty) {
      return _buildPlaceholder();
    }

    final trimmed = imagePath.trim();

    // 1. Chuỗi Data URI hoặc Base64
    if (trimmed.startsWith('data:image')) {
      try {
        // Tách phần tiền tố MIME (ví dụ 'data:image/jpeg;base64,') để lấy chuỗi Base64 thuần
        final commaIndex = trimmed.indexOf(',');
        final base64Str = commaIndex != -1 ? trimmed.substring(commaIndex + 1) : trimmed;
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        );
      } catch (_) {
        // Giải mã Base64 thất bại -> hiển thị ảnh thay thế mặc định
        return _buildPlaceholder();
      }
    }

    // 2. Đường dẫn URL Internet (http / https)
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        // Hiển thị vòng xoay tải ảnh trong lúc đang tải dữ liệu từ mạng
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: Colors.grey.withValues(alpha: 0.1),
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        },
      );
    }

    // 3. File cục bộ từ bộ nhớ máy (Android / iOS)
    // Chỉ đọc dart:io File trên nền tảng native (tránh lỗi Unsupported trên Flutter Web)
    if (!kIsWeb) {
      try {
        final file = File(trimmed);
        if (file.existsSync()) {
          return Image.file(
            file,
            fit: fit,
            width: width,
            height: height,
            errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
          );
        }
      } catch (_) {}
    }

    return _buildPlaceholder();
  }

  /// Tạo widget giữ chỗ mặc định (hoặc [errorWidget] nếu có) khi không tải được ảnh.
  Widget _buildPlaceholder() {
    return errorWidget ??
        Container(
          width: width,
          height: height,
          color: Colors.grey.withValues(alpha: 0.15),
          child: const Center(
            child: Icon(Icons.image, size: 36, color: Colors.grey),
          ),
        );
  }
}
