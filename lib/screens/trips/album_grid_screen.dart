import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/memory.dart';
import '../../models/trip.dart';
import '../../providers/trip_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/image_picker_widget.dart';

class AlbumGridScreen extends StatefulWidget {
  const AlbumGridScreen({super.key});

  @override
  State<AlbumGridScreen> createState() => _AlbumGridScreenState();
}

class _AlbumGridScreenState extends State<AlbumGridScreen> {
  int? _selectedTripId;

  void _showAddMemoryDialog(BuildContext context, List<Trip> trips, int? activeTripId) {
    if (trips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng tạo ít nhất một chuyến đi trước khi thêm ảnh!')),
      );
      return;
    }

    int chosenTripId = activeTripId ?? trips.first.id!;
    final captionCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    String imagePath = '';
    double rating = 5.0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Thêm ảnh kỷ niệm'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: chosenTripId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Thuộc chuyến đi *',
                    prefixIcon: Icon(Icons.card_travel),
                  ),
                  items: trips
                      .where((t) => t.id != null)
                      .map((t) => DropdownMenuItem<int>(
                            value: t.id!,
                            child: Text(t.title, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => chosenTripId = val);
                  },
                ),
                const SizedBox(height: 12),
                ImagePickerWidget(
                  label: 'Ảnh kỷ niệm',
                  initialImage: imagePath,
                  onImageSelected: (path) => imagePath = path,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: captionCtrl,
                  decoration: const InputDecoration(labelText: 'Chú thích ảnh *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: locationCtrl,
                  decoration: const InputDecoration(labelText: 'Địa điểm chụp'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text('Đánh giá: ${rating.toStringAsFixed(1)} ★'),
                    Expanded(
                      child: Slider(
                        value: rating,
                        min: 1,
                        max: 5,
                        divisions: 8,
                        onChanged: (v) => setDialogState(() => rating = v),
                      ),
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
                if (captionCtrl.text.trim().isEmpty || imagePath.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Vui lòng chọn ảnh và nhập chú thích!')),
                  );
                  return;
                }
                final selectedTrip = trips.firstWhere(
                  (t) => t.id == chosenTripId,
                  orElse: () => trips.first,
                );
                await context.read<TripProvider>().addMemory(
                  TripMemory(
                    tripId: chosenTripId,
                    imagePath: imagePath.trim(),
                    caption: captionCtrl.text.trim(),
                    location: locationCtrl.text.trim().isEmpty
                        ? selectedTrip.destination
                        : locationCtrl.text.trim(),
                    date: DateTime.now(),
                    rating: rating,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Lưu ảnh'),
            ),
          ],
        ),
      ),
    );
  }

  void _showImageDetail(BuildContext context, TripMemory memory) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: AppImage(imagePath: memory.imagePath, fit: BoxFit.contain),
            ),
            ListTile(
              title: Text(memory.caption, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${memory.location} • ${Formatters.formatDate(memory.date)}'),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripProvider = context.watch<TripProvider>();
    final trips = tripProvider.trips;
    final allMemories = tripProvider.allMemories;

    final int? effectiveTripId =
        (_selectedTripId != null && trips.any((t) => t.id == _selectedTripId))
            ? _selectedTripId
            : null;
    final memories = effectiveTripId == null
        ? allMemories
        : allMemories.where((m) => m.tripId == effectiveTripId).toList();

    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMemoryDialog(context, trips, effectiveTripId),
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Thêm ảnh'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => OrientationBuilder(
          builder: (context, orientation) {
            final crossAxisCount = orientation == Orientation.portrait ? 2 : 3;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Lưới Album Ảnh Kỷ Niệm',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('${memories.length} khoảnh khắc được lưu giữ',
                              style: const TextStyle(fontSize: 13, color: Colors.grey)),
                        ],
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Chip(
                          avatar: Icon(
                            isLandscape ? Icons.screen_lock_landscape : Icons.screen_lock_portrait,
                            size: 16,
                          ),
                          label: Text(
                            orientation == Orientation.portrait ? '2 Cột (Đứng)' : '3 Cột (Ngang)',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (trips.isNotEmpty)
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: trips.length + 1,
                      separatorBuilder: (context, index) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return ChoiceChip(
                            label: const Text('Tất cả'),
                            selected: effectiveTripId == null,
                            onSelected: (_) => setState(() => _selectedTripId = null),
                          );
                        }
                        final trip = trips[index - 1];
                        return ChoiceChip(
                          label: Text(trip.title),
                          selected: effectiveTripId == trip.id,
                          onSelected: (_) => setState(() => _selectedTripId = trip.id),
                        );
                      },
                    ),
                  ),
                Expanded(
                  child: memories.isEmpty
                      ? EmptyState(
                          icon: Icons.photo_library_outlined,
                          title: effectiveTripId == null ? 'Bộ sưu tập trống' : 'Chưa có ảnh cho chuyến đi này',
                          message: trips.isEmpty
                              ? 'Hãy tạo một chuyến đi trước rồi thêm ảnh kỷ niệm nhé!'
                              : 'Nhấn nút "Thêm ảnh" bên dưới để lưu khoảnh khắc mới!',
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.78,
                          ),
                          itemCount: memories.length,
                          itemBuilder: (context, index) => _buildMemoryTile(context, memories[index]),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMemoryTile(BuildContext context, TripMemory memory) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showImageDetail(context, memory),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(imagePath: memory.imagePath, fit: BoxFit.cover),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 12),
                          const SizedBox(width: 2),
                          Text(memory.rating.toStringAsFixed(1),
                              style: const TextStyle(color: Colors.white, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(memory.caption,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text(memory.location,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
