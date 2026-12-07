import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/memory.dart';
import '../../models/trip.dart';
import '../../providers/trip_provider.dart';
import '../../services/weather_api_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';
import '../../widgets/image_picker_widget.dart';
import '../weather/weather_screen.dart';
import 'trip_form_screen.dart';

class TripDetailScreen extends StatefulWidget {
  final int tripId;
  const TripDetailScreen({super.key, required this.tripId});

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  final _weatherApi = WeatherApiService();
  bool _isSyncing = false;

  void _showAddMemoryDialog(BuildContext context, int tripId) {
    final captionCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    String imagePath = 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80';
    double rating = 5.0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Thêm kỷ niệm ảnh mới'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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

  Future<void> _handlePostBackup(Trip trip) async {
    setState(() => _isSyncing = true);
    try {
      final res = await _weatherApi.postTripBackupToServer(
        tripTitle: trip.title,
        destination: trip.destination,
        budget: trip.budget,
        travelerEmail: 'user@traveldiary.com',
      );
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.cloud_done, color: Colors.green, size: 48),
          title: const Text('REST API POST Thành công!'),
          content: Text(
            '${res['serverMessage']}\n\n'
            '• Server: reqres.in (HTTP 201 Created)\n'
            '• Server ID: ${res['data']['id'] ?? 'auto'}\n'
            '• Thời gian: ${res['data']['createdAt'] ?? ''}',
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng'))],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi HTTP POST: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tripProvider = context.watch<TripProvider>();
    final trip = tripProvider.trips.where((t) => t.id == widget.tripId).firstOrNull;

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
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => WeatherScreen(prefilledCity: trip.destination)),
                    ),
                    icon: const Icon(Icons.wb_sunny_outlined, color: Colors.amber),
                    label: const Text('Xem Thời tiết'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSyncing ? null : () => _handlePostBackup(trip),
                    icon: _isSyncing
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.cloud_upload_outlined, color: Colors.blue),
                    label: const Text('Sync HTTP POST'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text('Lịch trình chi tiết', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: SizedBox(width: double.infinity, child: Text(trip.itinerary, style: const TextStyle(height: 1.5))),
              ),
            ),
            const SizedBox(height: 18),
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
