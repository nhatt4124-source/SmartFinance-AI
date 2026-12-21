import 'package:intl/intl.dart';

class CurrencyFormat {
  static final NumberFormat _formatter = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: 'đ',
    decimalDigits: 0,
  );

  static final NumberFormat _numberOnlyFormatter = NumberFormat.decimalPattern('vi_VN');

  /// Định dạng đầy đủ có ký hiệu đ: 1.500.000 đ
  static String formatVN(int amount) {
    return _formatter.format(amount).trim();
  }

  /// Định dạng có chữ VNĐ: 1.500.000 VNĐ
  static String formatWithSymbol(int amount) {
    return '${_numberOnlyFormatter.format(amount)} VNĐ';
  }

  /// Định dạng không kèm ký hiệu: 1.500.000
  static String formatNumberOnly(int amount) {
    return _numberOnlyFormatter.format(amount);
  }

  /// Định dạng rút gọn cho biểu đồ: 1.5M, 500k
  static String formatCompact(int amount) {
    if (amount >= 1000000000) {
      double val = amount / 1000000000;
      return '${val.toStringAsFixed(val.truncateToDouble() == val ? 0 : 1)} Tỷ';
    } else if (amount >= 1000000) {
      double val = amount / 1000000;
      return '${val.toStringAsFixed(val.truncateToDouble() == val ? 0 : 1)} Tr';
    } else if (amount >= 1000) {
      double val = amount / 1000;
      return '${val.toStringAsFixed(val.truncateToDouble() == val ? 0 : 1)} K';
    }
    return amount.toString();
  }

  /// Parse từ chuỗi số (có thể có dấu chấm hoặc phẩy) ra int
  static int parse(String input) {
    if (input.isEmpty) return 0;
    // Bỏ tất cả ký tự không phải số
    final clean = input.replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(clean) ?? 0;
  }
}

