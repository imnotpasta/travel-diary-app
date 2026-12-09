import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/trip.dart';
import '../../providers/trip_provider.dart';
import '../../widgets/image_picker_widget.dart';

/// Màn hình Biểu mẫu Tạo mới hoặc Chỉnh sửa Chuyến đi, lưu trữ vào cơ sở dữ liệu SQLite.
/// Sử dụng StatefulWidget để quản lý Form, các TextEditingController, ngày khởi hành và trạng thái lưu.
class TripFormScreen extends StatefulWidget {
  /// Chuyến đi cần chỉnh sửa (nếu null thì màn hình hoạt động ở chế độ tạo mới).
  final Trip? tripToEdit;

  const TripFormScreen({super.key, this.tripToEdit});

  @override
  State<TripFormScreen> createState() => _TripFormScreenState();
}

/// State của [TripFormScreen], khởi tạo dữ liệu ban đầu, chọn ngày và kiểm tra hợp lệ trước khi lưu.
class _TripFormScreenState extends State<TripFormScreen> {
  // Khóa toàn cục của Form dùng để kiểm tra hợp lệ (validate) toàn bộ trường nhập
  final _formKey = GlobalKey<FormState>();

  // Các TextEditingController quản lý dữ liệu nhập của chuyến đi
  late TextEditingController _titleController;
  late TextEditingController _destinationController;
  late TextEditingController _budgetController;
  late TextEditingController _itineraryController;
  late TextEditingController _coverImageController;

  // Ngày khởi hành được chọn (mặc định là 7 ngày sau nếu tạo mới)
  late DateTime _selectedDate;
  // Cờ đánh dấu đang lưu dữ liệu để vô hiệu hóa nút bấm
  bool _isSaving = false;

  /// Khởi tạo giá trị mặc định cho các controller từ [widget.tripToEdit] nếu đang ở chế độ chỉnh sửa.
  @override
  void initState() {
    super.initState();
    final t = widget.tripToEdit;
    _titleController = TextEditingController(text: t?.title ?? '');
    _destinationController = TextEditingController(text: t?.destination ?? '');
    _budgetController = TextEditingController(text: t != null ? t.budget.toStringAsFixed(0) : '');
    _itineraryController = TextEditingController(text: t?.itinerary ?? '');
    _coverImageController = TextEditingController(text: t?.coverImage ?? '');
    _selectedDate = t?.startDate ?? DateTime.now().add(const Duration(days: 7));
  }

  /// Giải phóng bộ nhớ của tất cả TextEditingController khi đóng màn hình.
  @override
  void dispose() {
    _titleController.dispose();
    _destinationController.dispose();
    _budgetController.dispose();
    _itineraryController.dispose();
    _coverImageController.dispose();
    super.dispose();
  }

  /// Mở hộp thoại chọn ngày (DatePicker) và cập nhật [_selectedDate] khi người dùng xác nhận.
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  /// Kiểm tra hợp lệ Form và lưu chuyến đi (thêm mới hoặc cập nhật) thông qua [TripProvider].
  Future<void> _saveTrip() async {
    // Dừng lại nếu dữ liệu nhập chưa hợp lệ
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final title = _titleController.text.trim();
      final destination = _destinationController.text.trim();
      // Loại bỏ ký tự không phải số trước khi chuyển đổi chi phí sang kiểu double
      final budget = double.tryParse(_budgetController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0;
      final itinerary = _itineraryController.text.trim();
      // Dùng ảnh bìa mặc định nếu người dùng không chọn ảnh
      final cover = _coverImageController.text.trim().isNotEmpty
          ? _coverImageController.text.trim()
          : 'https://images.unsplash.com/photo-1469854523086-cc02fe5d8800?auto=format&fit=crop&w=800&q=80';

      final provider = context.read<TripProvider>();

      // Phân nhánh: cập nhật chuyến đi hiện có hoặc thêm chuyến đi mới vào SQLite
      if (widget.tripToEdit != null) {
        final updated = widget.tripToEdit!.copyWith(
          title: title,
          destination: destination,
          startDate: _selectedDate,
          budget: budget,
          itinerary: itinerary,
          coverImage: cover,
        );
        await provider.updateTrip(updated);
      } else {
        final newTrip = Trip(
          title: title,
          destination: destination,
          startDate: _selectedDate,
          budget: budget,
          itinerary: itinerary,
          coverImage: cover,
        );
        await provider.addTrip(newTrip);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.tripToEdit != null
                ? 'Đã cập nhật chuyến đi thành công!'
                : 'Đã thêm chuyến đi mới vào cơ sở dữ liệu Sqflite!'),
            backgroundColor: Colors.green,
          ),
        );
        // Quay lại màn hình trước đó sau khi lưu thành công
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Xây dựng giao diện biểu mẫu nhập thông tin chuyến đi (tên, địa điểm, ngày, chi phí, ảnh bìa, lịch trình).
  @override
  Widget build(BuildContext context) {
    final isEditing = widget.tripToEdit != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Chỉnh sửa chuyến đi' : 'Tạo chuyến đi mới'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Tên chuyến đi
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Tên chuyến đi *',
                  hintText: 'Ví dụ: Nghỉ dưỡng Đà Nẵng - Hội An',
                  prefixIcon: Icon(Icons.bookmark_outline),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Vui lòng nhập tên chuyến đi' : null,
              ),
              const SizedBox(height: 16),

              // 2. Địa điểm
              TextFormField(
                controller: _destinationController,
                decoration: const InputDecoration(
                  labelText: 'Địa điểm du lịch *',
                  hintText: 'Ví dụ: Đà Lạt, Lâm Đồng',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Vui lòng nhập địa điểm' : null,
              ),
              const SizedBox(height: 16),

              // 3. Ngày khởi hành
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).inputDecorationTheme.fillColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Ngày khởi hành', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('dd/MM/yyyy').format(_selectedDate),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      const Text('Chọn ngày', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 4. Chi phí dự trù
              TextFormField(
                controller: _budgetController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Chi phí dự trù (VNĐ) *',
                  hintText: 'Ví dụ: 5000000',
                  prefixIcon: Icon(Icons.attach_money),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Vui lòng nhập chi phí dự trù';
                  final numVal = double.tryParse(val.replaceAll(RegExp(r'[^0-9]'), ''));
                  if (numVal == null || numVal <= 0) return 'Chi phí phải là số dương hợp lệ';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 5. Ảnh bìa chuyến đi (Chọn từ máy hoặc chụp ảnh)
              ImagePickerWidget(
                label: 'Ảnh bìa chuyến đi (Chọn từ máy / Chụp ảnh)',
                initialImage: _coverImageController.text,
                onImageSelected: (path) {
                  _coverImageController.text = path;
                },
              ),
              const SizedBox(height: 16),

              // 6. Lịch trình chi tiết
              TextFormField(
                controller: _itineraryController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Lịch trình chi tiết *',
                  hintText: 'Nhập các hoạt động theo ngày:\n- Ngày 1: Check-in, dạo phố cổ...\n- Ngày 2: Tour lặn biển ngắm san hô...\n- Ngày 3: Thưởng thức ẩm thực địa phương...',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 80),
                    child: Icon(Icons.list_alt_outlined),
                  ),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Vui lòng nhập lịch trình chi tiết' : null,
              ),
              const SizedBox(height: 28),

              // Nút Lưu chuyến đi
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveTrip,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _isSaving
                      ? 'Đang lưu vào SQLite...'
                      : (isEditing ? 'Cập nhật chuyến đi' : 'Lưu chuyến đi vào Sổ tay'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

