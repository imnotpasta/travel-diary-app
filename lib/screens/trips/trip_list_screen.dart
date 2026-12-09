import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/trip.dart';
import '../../providers/trip_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';
import '../../widgets/empty_state.dart';
import 'trip_detail_screen.dart';
import 'trip_form_screen.dart';

/// Màn hình Sổ tay Chuyến đi, hiển thị danh sách chuyến đi lưu trữ trong SQLite kèm tìm kiếm và thao tác CRUD.
/// Sử dụng StatefulWidget để quản lý TextEditingController cho thanh tìm kiếm và ScrollController cho danh sách.
class TripListScreen extends StatefulWidget {
  const TripListScreen({super.key});

  @override
  State<TripListScreen> createState() => _TripListScreenState();
}

/// State của [TripListScreen], xử lý tìm kiếm, làm mới danh sách và hộp thoại xác nhận xóa.
class _TripListScreenState extends State<TripListScreen> {
  // Controller quản lý từ khóa nhập trong thanh tìm kiếm
  final _searchController = TextEditingController();
  // Controller điều khiển cuộn danh sách chuyến đi
  final _scrollController = ScrollController();

  /// Giải phóng TextEditingController và ScrollController khi widget bị hủy.
  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Hiển thị hộp thoại (AlertDialog) xác nhận trước khi xóa chuyến đi và toàn bộ ảnh kỷ niệm liên quan.
  void _confirmDelete(BuildContext context, Trip trip) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text('Xóa chuyến đi "${trip.title}" cùng toàn bộ ảnh kỷ niệm?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          // Nút xác nhận xóa chuyến đi khỏi SQLite qua TripProvider
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              final provider = context.read<TripProvider>();
              Navigator.pop(ctx);
              await provider.deleteTrip(trip.id!);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Đã xóa "${trip.title}"')),
                );
              }
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  /// Xây dựng giao diện gồm thanh tìm kiếm, danh sách chuyến đi (hỗ trợ kéo để làm mới) và nút tạo mới.
  @override
  Widget build(BuildContext context) {
    // Lắng nghe TripProvider để tự động cập nhật khi thêm, sửa, xóa hoặc tìm kiếm chuyến đi
    final tripProvider = context.watch<TripProvider>();
    final trips = tripProvider.trips;

    return Scaffold(
      body: Column(
        children: [
          // Thanh tìm kiếm chuyến đi theo tên hoặc địa điểm
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Tìm chuyến đi theo tên hoặc địa điểm...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          tripProvider.searchTrips('');
                        },
                      )
                    : null,
              ),
              onChanged: tripProvider.searchTrips,
            ),
          ),
          // Phần thân: hiển thị loading, trạng thái trống hoặc danh sách thẻ chuyến đi
          Expanded(
            child: tripProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : trips.isEmpty
                    ? EmptyState(
                        icon: Icons.card_travel,
                        title: 'Chưa có chuyến đi nào',
                        message: 'Lên kế hoạch và lưu giữ hành trình ngay hôm nay!',
                        actionText: 'Tạo chuyến đi mới',
                        onAction: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const TripFormScreen()),
                        ),
                      )
                    // RefreshIndicator cho phép kéo xuống để tải lại danh sách từ SQLite
                    : RefreshIndicator(
                        onRefresh: tripProvider.loadTrips,
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: trips.length,
                          itemBuilder: (context, index) => _buildTripCard(context, trips[index]),
                        ),
                      ),
          ),
        ],
      ),
      // Ẩn nút nổi khi danh sách trống (vì EmptyState đã có nút Tạo chuyến đi mới)
      floatingActionButton: trips.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TripFormScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Thêm chuyến đi'),
            ),
    );
  }

  /// Xây dựng thẻ hiển thị thông tin tóm tắt của một chuyến đi, hỗ trợ mở chi tiết và menu sửa/xóa.
  Widget _buildTripCard(BuildContext context, Trip trip) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Chạm vào thẻ để điều hướng sang màn hình Chi tiết Chuyến đi
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: trip.id!)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh bìa chuyến đi (nếu có)
            if (trip.coverImage != null && trip.coverImage!.isNotEmpty)
              SizedBox(
                height: 150,
                width: double.infinity,
                child: AppImage(imagePath: trip.coverImage!, fit: BoxFit.cover),
              ),
            ListTile(
              title: Text(trip.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text('${trip.destination} • ${Formatters.formatDate(trip.startDate)}'),
                  const SizedBox(height: 6),
                  // FittedBox giúp dòng chi phí tự thu nhỏ nếu chiều ngang màn hình hẹp
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Dự trù: ${Formatters.formatCurrency(trip.budget)}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              // Menu ba chấm cho phép chỉnh sửa hoặc xóa chuyến đi
              trailing: PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'edit') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => TripFormScreen(tripToEdit: trip)),
                    );
                  } else if (val == 'delete') {
                    _confirmDelete(context, trip);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                  PopupMenuItem(value: 'delete', child: Text('Xóa', style: TextStyle(color: Colors.red))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
