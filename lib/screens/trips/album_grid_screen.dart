import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/memory.dart';
import '../../models/trip.dart';
import '../../providers/trip_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';
import '../../widgets/empty_state.dart';

/// Màn hình Lưới Album Ảnh Kỷ Niệm Responsive.
/// Sử dụng StatefulWidget để lưu trạng thái chuyến đi đang lọc (`_selectedTripId`) và kết hợp LayoutBuilder/OrientationBuilder.
class AlbumGridScreen extends StatefulWidget {
  const AlbumGridScreen({super.key});

  @override
  State<AlbumGridScreen> createState() => _AlbumGridScreenState();
}

/// State của [AlbumGridScreen], quản lý bộ lọc chuyến đi, hộp thoại chọn nhiều ảnh và xem ảnh phóng to.
class _AlbumGridScreenState extends State<AlbumGridScreen> {
  // ID chuyến đi đang được chọn để lọc ảnh (null nghĩa là hiển thị tất cả)
  int? _selectedTripId;
  final ImagePicker _picker = ImagePicker();

  /// Hiển thị hộp thoại cho phép chọn chuyến đi và chọn nhiều ảnh cùng lúc từ thư viện (hoặc chụp ảnh).
  void _showAddMemoryDialog(BuildContext context, List<Trip> trips, int? activeTripId) {
    // Yêu cầu phải có ít nhất một chuyến đi trước khi thêm ảnh kỷ niệm
    if (trips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng tạo ít nhất một chuyến đi trước khi thêm ảnh!')),
      );
      return;
    }

    int chosenTripId = activeTripId ?? trips.first.id!;
    final List<String> selectedPaths = [];
    bool isPicking = false;

    showDialog(
      context: context,
      // StatefulBuilder cho phép cập nhật danh sách ảnh đã chọn ngay bên trong Dialog
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Thêm ảnh vào Album'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Dropdown chọn chuyến đi gắn với các ảnh được thêm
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
                const SizedBox(height: 14),
                // Nút chọn nhiều ảnh từ thư viện máy (pickMultiImage) và chụp ảnh mới
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: isPicking
                            ? null
                            : () async {
                                setDialogState(() => isPicking = true);
                                try {
                                  final files = await _picker.pickMultiImage(
                                    imageQuality: 85,
                                    maxWidth: 1440,
                                  );
                                  if (files.isNotEmpty) {
                                    setDialogState(() {
                                      for (final f in files) {
                                        if (!selectedPaths.contains(f.path)) {
                                          selectedPaths.add(f.path);
                                        }
                                      }
                                    });
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    setDialogState(() => isPicking = false);
                                  }
                                }
                              },
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Chọn nhiều ảnh'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: isPicking
                          ? null
                          : () async {
                              setDialogState(() => isPicking = true);
                              try {
                                final file = await _picker.pickImage(
                                  source: ImageSource.camera,
                                  imageQuality: 85,
                                  maxWidth: 1440,
                                );
                                if (file != null) {
                                  setDialogState(() => selectedPaths.add(file.path));
                                }
                              } finally {
                                if (ctx.mounted) {
                                  setDialogState(() => isPicking = false);
                                }
                              }
                            },
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Chụp'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Xem trước danh sách các ảnh vừa chọn kèm nút bỏ chọn từng ảnh
                if (selectedPaths.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.withValues(alpha: 0.4)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Chưa chọn ảnh nào. Nhấn "Chọn nhiều ảnh" để chọn từ thư viện.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  )
                else ...[
                  Text(
                    'Đã chọn ${selectedPaths.length} ảnh:',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(selectedPaths.length, (i) {
                      return Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox(
                              width: 72,
                              height: 72,
                              child: AppImage(imagePath: selectedPaths[i], fit: BoxFit.cover),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: InkWell(
                              onTap: () => setDialogState(() => selectedPaths.removeAt(i)),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close, size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
            // Lưu toàn bộ các ảnh đã chọn vào SQLite qua TripProvider
            ElevatedButton(
              onPressed: () async {
                if (selectedPaths.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Vui lòng chọn ít nhất 1 ảnh!')),
                  );
                  return;
                }
                final selectedTrip = trips.firstWhere(
                  (t) => t.id == chosenTripId,
                  orElse: () => trips.first,
                );
                final provider = context.read<TripProvider>();
                for (final path in selectedPaths) {
                  await provider.addMemory(
                    TripMemory(
                      tripId: chosenTripId,
                      imagePath: path,
                      caption: selectedTrip.title,
                      location: selectedTrip.destination,
                      date: DateTime.now(),
                      rating: 5.0,
                    ),
                  );
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(selectedPaths.isEmpty ? 'Lưu ảnh' : 'Lưu (${selectedPaths.length}) ảnh'),
            ),
          ],
        ),
      ),
    );
  }

  /// Hiển thị Dialog phóng to ảnh kỷ niệm cùng ngày lưu.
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
              title: Text('Ngày lưu: ${Formatters.formatDate(memory.date)}'),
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

  /// Xây dựng giao diện lưới album responsive (tự động đổi số cột theo hướng màn hình).
  @override
  Widget build(BuildContext context) {
    final tripProvider = context.watch<TripProvider>();
    final trips = tripProvider.trips;
    final allMemories = tripProvider.allMemories;

    // Nếu chuyến đi đang lọc bị xóa thì tự động quay về 'Tất cả' (null)
    final int? effectiveTripId =
        (_selectedTripId != null && trips.any((t) => t.id == _selectedTripId))
            ? _selectedTripId
            : null;
    // Lọc danh sách ảnh kỷ niệm theo chuyến đi đang chọn
    final memories = effectiveTripId == null
        ? allMemories
        : allMemories.where((m) => m.tripId == effectiveTripId).toList();

    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      // Nút nổi cho phép thêm ảnh kỷ niệm trực tiếp tại màn hình Lưới Album
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMemoryDialog(context, trips, effectiveTripId),
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Thêm ảnh'),
      ),
      // Kết hợp LayoutBuilder & OrientationBuilder để hiển thị 2 cột (đứng) hoặc 3 cột (ngang)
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
                // Thanh chip cuộn ngang lọc nhanh ảnh theo từng chuyến đi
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
                            childAspectRatio: 1.0,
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

  /// Xây dựng một ô ảnh gọn gàng trong lưới GridView (chỉ hiển thị ảnh, không kèm chú thích/địa điểm/đánh giá).
  Widget _buildMemoryTile(BuildContext context, TripMemory memory) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Nhấn vào thẻ để mở Dialog xem ảnh phóng to
        onTap: () => _showImageDetail(context, memory),
        child: AppImage(imagePath: memory.imagePath, fit: BoxFit.cover),
      ),
    );
  }
}
