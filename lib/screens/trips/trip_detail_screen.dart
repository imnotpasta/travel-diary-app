import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/memory.dart';
import '../../providers/trip_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';
import '../../widgets/image_picker_widget.dart';
import '../weather/weather_screen.dart';
import 'trip_form_screen.dart';

/// Màn hình Chi tiết Chuyến đi, hiển thị thông tin lịch trình, nút xem thời tiết và album ảnh kỷ niệm (SQLite).
/// Sử dụng StatefulWidget để kích hoạt cập nhật lại danh sách ảnh kỷ niệm sau khi thêm hoặc xóa.
class TripDetailScreen extends StatefulWidget {
  /// ID của chuyến đi cần hiển thị chi tiết.
  final int tripId;
  const TripDetailScreen({super.key, required this.tripId});

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

/// State của [TripDetailScreen], quản lý hộp thoại thêm ảnh kỷ niệm và hiển thị dữ liệu từ [TripProvider].
class _TripDetailScreenState extends State<TripDetailScreen> {

  /// Hiển thị hộp thoại (AlertDialog) cho phép người dùng thêm ảnh kỷ niệm mới vào chuyến đi hiện tại.
  void _showAddMemoryDialog(BuildContext context, int tripId) {
    final captionCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    String imagePath = 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80';
    double rating = 5.0;

    showDialog(
      context: context,
      // StatefulBuilder giúp cập nhật số sao đánh giá ngay trong Dialog mà không cần rebuild toàn màn hình
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Thêm kỷ niệm ảnh mới'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Widget chọn ảnh kỷ niệm
                ImagePickerWidget(
                  label: 'Ảnh kỷ niệm',
                  initialImage: imagePath,
                  onImageSelected: (path) => imagePath = path,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: captionCtrl,
                  decoration: const InputDecoration(labelText: 'Chú thích kỷ niệm'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: locationCtrl,
                  decoration: const InputDecoration(labelText: 'Địa điểm chụp'),
                ),
                const SizedBox(height: 12),
                // Hàng chọn đánh giá 1-5 sao bằng các IconButton
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Đánh giá:'),
                    Row(
                      children: List.generate(5, (i) {
                        return IconButton(
                          iconSize: 22,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(i < rating ? Icons.star : Icons.star_border, color: Colors.amber),
                          onPressed: () => setDialogState(() => rating = i + 1.0),
                        );
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
            // Lưu ảnh kỷ niệm vào SQLite thông qua TripProvider và làm mới màn hình
            ElevatedButton(
              onPressed: () async {
                if (imagePath.trim().isEmpty) return;
                final memory = TripMemory(
                  tripId: tripId,
                  imagePath: imagePath.trim(),
                  caption: captionCtrl.text.trim().isEmpty ? 'Kỷ niệm chuyến đi' : captionCtrl.text.trim(),
                  location: locationCtrl.text.trim().isEmpty ? 'Địa điểm du lịch' : locationCtrl.text.trim(),
                  date: DateTime.now(),
                  rating: rating,
                );
                await context.read<TripProvider>().addMemory(memory);
                if (context.mounted) {
                  Navigator.pop(ctx);
                  setState(() {});
                }
              },
              child: const Text('Lưu ảnh'),
            ),
          ],
        ),
      ),
    );
  }

  /// Xây dựng giao diện chi tiết chuyến đi gồm ảnh bìa, thẻ thông tin, lịch trình và danh sách ảnh kỷ niệm.
  @override
  Widget build(BuildContext context) {
    // Lắng nghe TripProvider để lấy thông tin mới nhất của chuyến đi (kể cả sau khi chỉnh sửa)
    final tripProvider = context.watch<TripProvider>();
    final trip = tripProvider.trips.where((t) => t.id == widget.tripId).firstOrNull;

    // Xử lý trường hợp chuyến đi không tồn tại hoặc vừa bị xóa
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết chuyến đi')),
        body: const Center(child: Text('Không tìm thấy thông tin chuyến đi!')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(trip.title),
        actions: [
          // Nút mở màn hình TripFormScreen để chỉnh sửa thông tin chuyến đi
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => TripFormScreen(tripToEdit: trip)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh bìa chuyến đi (nếu có)
            if (trip.coverImage != null && trip.coverImage!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 190,
                  width: double.infinity,
                  child: AppImage(imagePath: trip.coverImage!, fit: BoxFit.cover),
                ),
              ),
            const SizedBox(height: 14),
            // Thẻ thông tin tổng quan: Địa điểm, Ngày khởi hành và Dự trù chi phí
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.location_on, color: Colors.teal),
                    title: const Text('Địa điểm'),
                    subtitle: Text(trip.destination, style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.calendar_month, color: Colors.orange),
                    title: const Text('Khởi hành'),
                    subtitle: Text(Formatters.formatDate(trip.startDate), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.payments, color: Colors.green),
                    title: const Text('Dự trù chi phí'),
                    subtitle: Text(Formatters.formatCurrency(trip.budget), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Nút điều hướng sang WeatherScreen với tên thành phố được điền sẵn
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => WeatherScreen(prefilledCity: trip.destination)),
                ),
                icon: const Icon(Icons.wb_sunny_outlined, color: Colors.amber),
                label: const Text('Xem Thời tiết'),
              ),
            ),
            const SizedBox(height: 18),
            // Phần Lịch trình chi tiết
            const Text('Lịch trình chi tiết', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: SizedBox(width: double.infinity, child: Text(trip.itinerary, style: const TextStyle(height: 1.5))),
              ),
            ),
            const SizedBox(height: 18),
            // Tiêu đề khu vực Album ảnh kỷ niệm và nút thêm ảnh
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Album ảnh kỷ niệm (Sqflite)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () => _showAddMemoryDialog(context, trip.id!),
                  icon: const Icon(Icons.add_a_photo, size: 18),
                  label: const Text('Thêm ảnh'),
                ),
              ],
            ),
            // FutureBuilder tải bất đồng bộ danh sách ảnh kỷ niệm của chuyến đi từ cơ sở dữ liệu SQLite
            FutureBuilder<List<TripMemory>>(
              future: tripProvider.getMemoriesForTrip(trip.id!),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final memories = snapshot.data!;
                if (memories.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: Text('Chưa có ảnh nào. Nhấn "Thêm ảnh" để lưu kỷ niệm!')),
                  );
                }
                // Danh sách ảnh kỷ niệm (tắt cuộn riêng để cuộn chung với SingleChildScrollView bên ngoài)
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: memories.length,
                  itemBuilder: (context, index) {
                    final mem = memories[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: AppImage(imagePath: mem.imagePath, width: 56, height: 56, fit: BoxFit.cover),
                        ),
                        title: Text(mem.caption, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${mem.location} • ⭐ ${mem.rating.toStringAsFixed(1)}'),
                        // Nút xóa kỷ niệm ảnh khỏi SQLite và cập nhật lại UI
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () async {
                            await tripProvider.deleteMemory(mem.id!);
                            setState(() {});
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
