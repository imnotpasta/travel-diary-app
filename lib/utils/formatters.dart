import 'package:intl/intl.dart';

/// Lớp tiện ích chứa các hàm định dạng tiền tệ và ngày giờ chuẩn Việt Nam.
class Formatters {
  /// Bộ định dạng tiền tệ VNĐ theo chuẩn locale 'vi_VN' (không lấy phần thập phân).
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );

  /// Bộ định dạng ngày dạng `dd/MM/yyyy`.
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  /// Bộ định dạng ngày giờ dạng `dd/MM/yyyy HH:mm`.
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

  /// Định dạng số tiền [amount] sang chuỗi tiền tệ VNĐ (ví dụ: `1.500.000 ₫`).
  static String formatCurrency(double amount) {
    return _currencyFormat.format(amount);
  }

  /// Định dạng đối tượng [date] thành chuỗi ngày `dd/MM/yyyy`.
  static String formatDate(DateTime date) {
    return _dateFormat.format(date);
  }

  /// Định dạng đối tượng [date] thành chuỗi ngày giờ `dd/MM/yyyy HH:mm`.
  static String formatDateTime(DateTime date) {
    return _dateTimeFormat.format(date);
  }
}

