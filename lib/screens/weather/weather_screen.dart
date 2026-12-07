import 'package:flutter/material.dart';
import '../../models/weather_model.dart';
import '../../services/auth_service.dart';
import '../../services/weather_api_service.dart';

class WeatherScreen extends StatefulWidget {
  final String? prefilledCity;
  const WeatherScreen({super.key, this.prefilledCity});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final _weatherApi = WeatherApiService();
  final _cityController = TextEditingController();
  final _popularCities = const ['Đà Lạt', 'Phú Quốc', 'Sa Pa', 'Đà Nẵng', 'Hà Nội', 'Nha Trang', 'Hội An'];

  Future<WeatherModel>? _weatherFuture;
  String _currentQuery = 'Đà Lạt';
  bool _isPosting = false;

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

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  void _fetchWeather() {
    setState(() {
      _currentQuery = _cityController.text.trim();
      _weatherFuture = _weatherApi.fetchWeatherByCity(_currentQuery);
    });
  }

  Future<void> _sendHttpPostDemo() async {
    setState(() => _isPosting = true);
    try {
      final res = await _weatherApi.postTripBackupToServer(
        tripTitle: 'Hành trình khám phá $_currentQuery',
        destination: _currentQuery,
        budget: 5000000.0,
        travelerEmail: AuthService().currentUser?.email ?? 'user@traveldiary.com',
      );
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.cloud_done, color: Colors.green, size: 48),
          title: const Text('REST API POST (201 Created)'),
          content: Text(
            '${res['serverMessage']}\n\n'
            'Name: ${res['data']['name']}\n'
            'Job: ${res['data']['job']}\n'
            'ID: ${res['data']['id']}\n'
            'CreatedAt: ${res['data']['createdAt']}',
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
      if (mounted) setState(() => _isPosting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            const SizedBox(height: 18),
            Card(
              child: ListTile(
                leading: const Icon(Icons.http, color: Colors.teal, size: 32),
                title: const Text('HTTP POST Backend Demo', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Gửi JSON lên reqres.in/api/users nhận mã 201 Created'),
                trailing: ElevatedButton(
                  onPressed: _isPosting ? null : _sendHttpPostDemo,
                  child: _isPosting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Gửi POST'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherCard(BuildContext context, WeatherModel weather) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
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

  Widget _stat(String label, String value, IconData icon) => Column(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      );
}
