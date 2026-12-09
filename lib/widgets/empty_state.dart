import 'package:flutter/material.dart';

/// Widget hiển thị trạng thái trống (Empty State) kèm biểu tượng, thông báo và nút hành động tùy chọn.
class EmptyState extends StatelessWidget {
  /// Biểu tượng minh họa hiển thị ở trung tâm.
  final IconData icon;

  /// Tiêu đề chính mô tả trạng thái trống.
  final String title;

  /// Nội dung hướng dẫn hoặc giải thích chi tiết cho người dùng.
  final String message;

  /// Nhãn của nút hành động (nếu null sẽ ẩn nút).
  final String? actionText;

  /// Hàm callback được gọi khi người dùng nhấn nút hành động.
  final VoidCallback? onAction;

  /// Khởi tạo widget [EmptyState].
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Biểu tượng mờ theo màu chủ đạo của Theme hiện tại
            Icon(
              icon,
              size: 72,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            // Chỉ hiển thị nút bấm khi có cả nhãn và callback xử lý
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

