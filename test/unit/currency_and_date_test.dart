import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance_ai/core/utils/currency_format.dart';
import 'package:smartfinance_ai/core/utils/date_formatters.dart';

void main() {
  group('CurrencyFormat Tests', () {
    test('formatVN correctly formats VNĐ currency', () {
      expect(CurrencyFormat.formatVN(0), contains('0'));
      expect(CurrencyFormat.formatVN(1500000), contains('1.500.000'));
      expect(CurrencyFormat.formatVN(25000000), contains('25.000.000'));
    });

    test('formatWithSymbol formats with VNĐ text suffix', () {
      expect(CurrencyFormat.formatWithSymbol(500000), contains('500.000 VNĐ'));
    });

    test('formatCompact formats large numbers into K, Tr, Tỷ', () {
      expect(CurrencyFormat.formatCompact(500), '500');
      expect(CurrencyFormat.formatCompact(50000), '50 K');
      expect(CurrencyFormat.formatCompact(1500000), '1.5 Tr');
      expect(CurrencyFormat.formatCompact(2000000000), '2 Tỷ');
    });

    test('parse correctly extracts integer from user string inputs', () {
      expect(CurrencyFormat.parse(''), 0);
      expect(CurrencyFormat.parse('1.500.000'), 1500000);
      expect(CurrencyFormat.parse('25,000,000 VNĐ'), 25000000);
      expect(CurrencyFormat.parse('500000'), 500000);
    });
  });

  group('DateFormatters Tests', () {
    test('formatDate and formatFriendlyDate work properly', () {
      final now = DateTime.now();
      expect(DateFormatters.formatFriendlyDate(now), 'Hôm nay');

      final yesterday = now.subtract(const Duration(days: 1));
      expect(DateFormatters.formatFriendlyDate(yesterday), 'Hôm qua');

      final date = DateTime(2026, 11, 20);
      expect(DateFormatters.formatDate(date), '20/11/2026');
      expect(DateFormatters.toIsoDateOnly(date), '2026-11-20');
    });

    test('isSameDay correctly identifies same or different calendar dates', () {
      final d1 = DateTime(2026, 5, 10, 8, 30);
      final d2 = DateTime(2026, 5, 10, 22, 15);
      final d3 = DateTime(2026, 5, 11, 8, 30);

      expect(DateFormatters.isSameDay(d1, d2), isTrue);
      expect(DateFormatters.isSameDay(d1, d3), isFalse);
    });
  });
}

