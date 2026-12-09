import 'package:flutter/material.dart';
import '../../models/weather_model.dart';
import '../../services/auth_service.dart';
import '../../services/weather_api_service.dart';

/// Màn hình Tra cứu Thời tiết theo thành phố thông qua REST API.
/// Sử dụng StatefulWidget kết hợp FutureBuilder để quản lý từ khóa tìm kiếm và hiển thị kết quả bất đồng bộ.
class WeatherScreen extends StatefulWidget {
  /// Tên thành phố được truyền sẵn (ví dụ khi mở từ màn hình Chi tiết Chuyến đi).
  final String? prefilledCity;
  const WeatherScreen({super.key, this.prefilledCity});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

/// State của [WeatherScreen], quản lý TextEditingController, danh sách thành phố gợi ý và Future gọi API thời tiết.
class _WeatherScreenState extends State<WeatherScreen> {
  // Dịch vụ gọi REST API lấy thông tin thời tiết
  final _weatherApi = WeatherApiService();
  // Controller quản lý ô nhập tên thành phố
  final _cityController = TextEditingController();
  // Danh sách các điểm đến phổ biến hiển thị dạng ChoiceChip để chọn nhanh
  final _popularCities = const ['Đà Lạt', 'Phú Quốc', 'Sa Pa', 'Đà Nẵng', 'Hà Nội', 'Nha Trang', 'Hội An'];

  // Future lưu kết quả gọi API để truyền vào FutureBuilder
  Future<WeatherModel>? _weatherFuture;
  // Từ khóa thành phố hiện tại đang tra cứu
  String _currentQuery = 'Đà Lạt';

  /// Khởi tạo thành phố mặc định (ưu tiên [widget.prefilledCity], sau đó đến thành phố của user) và gọi API lần đầu.
  @override
  void initState() {
    super.initState();
    final userCity = AuthService().currentUser?.homeCity;
    _currentQuery = widget.prefilledCity?.isNotEmpty == true
        ? widget.prefilledCity!
        : (userCity?.isNotEmpty == true ? userCity! : 'Đà Lạt');
    _cityController.text = _currentQuery;
    _fetchWeather();
  }

  /// Giải phóng bộ nhớ của TextEditingController khi màn hình bị hủy.
  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  /// Kích hoạt gọi lại API thời tiết với tên thành phố hiện tại trong [_cityController].
  void _fetchWeather() {
    setState(() {
      _currentQuery = _cityController.text.trim();
      _weatherFuture = _weatherApi.fetchWeatherByCity(_currentQuery);
    });
  }

  /// Xây dựng giao diện gồm ô tìm kiếm, dãy chip thành phố gợi ý và FutureBuilder hiển thị kết quả thời tiết.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Ô nhập tên thành phố cần tra cứu thời tiết
            TextField(
              controller: _cityController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _fetchWeather(),
              decoration: InputDecoration(
                hintText: 'Nhập tên thành phố (Đà Lạt, Sa Pa...)...',
                prefixIcon: const Icon(Icons.search, color: Colors.teal),
                suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: _fetchWeather),
              ),
            ),
            const SizedBox(height: 12),
            // Hàng chip cuộn ngang giúp chọn nhanh các thành phố du lịch phổ biến
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _popularCities.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final city = _popularCities[i];
                  return ChoiceChip(
                    label: Text(city),
                    selected: _cityController.text.trim().toLowerCase() == city.toLowerCase(),
                    onSelected: (selected) {
                      if (selected) {
                        _cityController.text = city;
                        _fetchWeather();
                      }
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            // FutureBuilder xử lý 4 trạng thái của yêu cầu REST API: chưa chạy, đang tải, lỗi và có dữ liệu
            FutureBuilder<WeatherModel>(
              future: _weatherFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.none) {
                  return const Card(child: Padding(padding: EdgeInsets.all(24), child: Text('Nhập địa điểm để tra cứu.')));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(36),
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: Colors.teal),
                          SizedBox(height: 12),
                          Text('Đang tải dữ liệu REST API...'),
                        ],
                      ),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(Icons.cloud_off, size: 42, color: Colors.redAccent),
                          const SizedBox(height: 8),
                          Text('Lỗi: ${snapshot.error}', textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(onPressed: _fetchWeather, icon: const Icon(Icons.refresh), label: const Text('Thử lại')),
                        ],
                      ),
                    ),
                  );
                }
                if (snapshot.hasData) return _buildWeatherCard(context, snapshot.data!);
                return const SizedBox();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Xây dựng thẻ thông tin thời tiết chính (nhiệt độ, mô tả, chỉ số phụ) và thẻ gợi ý trang phục.
  Widget _buildWeatherCard(BuildContext context, WeatherModel weather) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        // Thẻ nền gradient hiển thị nhiệt độ và các chỉ số thời tiết
        Card(
          clipBehavior: Clip.antiAlias,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [primary.withValues(alpha: 0.85), primary]),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(weather.cityName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                        Text(weather.description, style: const TextStyle(color: Colors.white70)),
                      ],
                    ),
                    Text('${weather.temperature.toStringAsFixed(1)}°C',
                        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
                const Divider(color: Colors.white24, height: 28),
                // Hàng hiển thị 3 chỉ số: Cảm giác, Độ ẩm và Sức gió
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _stat('Cảm giác', '${weather.feelsLike.toStringAsFixed(1)}°C', Icons.thermostat),
                    _stat('Độ ẩm', '${weather.humidity}%', Icons.water_drop),
                    _stat('Sức gió', '${weather.windSpeed.toStringAsFixed(1)} km/h', Icons.air),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Thẻ gợi ý trang phục phù hợp với thời tiết hiện tại
        Card(
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: Colors.orangeAccent, child: Icon(Icons.checkroom, color: Colors.white)),
            title: const Text('Gợi ý trang phục', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(weather.outfitSuggestion),
          ),
        ),
      ],
    );
  }

  /// Tạo cột hiển thị một chỉ số thời tiết nhỏ (biểu tượng, giá trị và nhãn).
  Widget _stat(String label, String value, IconData icon) => Column(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      );
}
