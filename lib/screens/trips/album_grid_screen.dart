import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/memory.dart';
import '../../providers/trip_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_image.dart';
import '../../widgets/empty_state.dart';

class AlbumGridScreen extends StatelessWidget {
  const AlbumGridScreen({super.key});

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
    final memories = context.watch<TripProvider>().allMemories;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    if (memories.isEmpty) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.photo_library_outlined,
          title: 'Bộ sưu tập trống',
          message: 'Hãy thêm chuyến đi và lưu lại những bức ảnh kỷ niệm nhé!',
        ),
      );
    }

    return Scaffold(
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
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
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
