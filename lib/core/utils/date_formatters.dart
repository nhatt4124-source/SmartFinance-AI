import 'package:intl/intl.dart';

class DateFormatters {
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _monthYearFormat = DateFormat('MM/yyyy');
  static final DateFormat _isoFormat = DateFormat('yyyy-MM-dd HH:mm:ss');
  static final DateFormat _isoDateOnly = DateFormat('yyyy-MM-dd');

  static String formatDate(DateTime date) => _dateFormat.format(date);
  static String formatDateTime(DateTime date) => _dateTimeFormat.format(date);
  static String formatMonthYear(DateTime date) => 'Tháng ${_monthYearFormat.format(date)}';
  static String formatMonthYearShort(int month, int year) => '$month/$year';

  static String toIsoString(DateTime date) => _isoFormat.format(date);
  static String toIsoDateOnly(DateTime date) => _isoDateOnly.format(date);

  static DateTime parseIso(String isoString) {
    try {
      return DateTime.parse(isoString);
    } catch (_) {
      return DateTime.now();
    }
  }

  /// Trả về chuỗi ngày thân thiện: "Hôm nay", "Hôm qua", hoặc "dd/MM/yyyy"
  static String formatFriendlyDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDate = DateTime(date.year, date.month, date.day);

    final difference = today.difference(targetDate).inDays;

    if (difference == 0) {
      return 'Hôm nay';
    } else if (difference == 1) {
      return 'Hôm qua';
    } else if (difference == -1) {
      return 'Ngày mai';
    } else {
      return _dateFormat.format(date);
    }
  }

  /// Kiểm tra 2 ngày có cùng ngày/tháng/năm không
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
