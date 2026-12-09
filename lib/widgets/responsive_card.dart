import 'package:flutter/material.dart';

/// Widget thẻ [Card] tự động điều chỉnh lề ngang theo kích thước màn hình (điện thoại / tablet).
class ResponsiveCard extends StatelessWidget {
  /// Nội dung widget con hiển thị bên trong thẻ.
  final Widget child;

  /// Khoảng đệm bên trong thẻ (mặc định 16.0 ở cả 4 cạnh).
  final EdgeInsetsGeometry? padding;

  /// Hàm callback được gọi khi người dùng chạm vào thẻ (tùy chọn).
  final VoidCallback? onTap;

  /// Khởi tạo widget [ResponsiveCard].
  const ResponsiveCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.of(context).size.width;
        // Tự động tinh chỉnh lề ngang: màn hình lớn (> 600px) dùng lề rộng hơn để cân đối bố cục
        final double horizontalMargin = screenWidth > 600 ? 24 : 12;

        return Container(
          margin: EdgeInsets.symmetric(horizontal: horizontalMargin, vertical: 8),
          child: Card(
            // Sử dụng InkWell bo góc đồng bộ với CardTheme để tạo hiệu ứng gợn sóng khi chạm
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: padding ?? const EdgeInsets.all(16.0),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

