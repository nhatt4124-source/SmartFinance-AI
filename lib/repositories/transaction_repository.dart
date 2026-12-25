import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_constants.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  SupabaseClient get _client => Supabase.instance.client;

  /// Lấy danh sách giao dịch có join thông tin danh mục, hỗ trợ đầy đủ bộ lọc
  Future<List<TransactionModel>> getTransactions(
    String userId, {
    String? type,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
    String orderBy = 'transaction_date DESC, id DESC',
  }) async {
    var query = _client
        .from('transactions')
        .select('*, categories(name, icon, color)')
        .eq('user_id', userId);

    if (type != null && type.isNotEmpty && type != 'all') {
      query = query.eq('type', type);
    }

    if (categoryId != null) {
      query = query.eq('category_id', categoryId);
    }

    if (startDate != null) {
      final start = DateTime(startDate.year, startDate.month, startDate.day);
      query = query.gte('transaction_date', start.toIso8601String());
    }

    if (endDate != null) {
      final end = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
      query = query.lte('transaction_date', end.toIso8601String());
    }

    final List<dynamic> rows;
    if (orderBy == 'amount DESC') {
      rows = await query.order('amount', ascending: false);
    } else if (orderBy.contains('ASC')) {
      rows = await query.order('transaction_date', ascending: true);
    } else {
      rows = await query.order('transaction_date', ascending: false);
    }

    var list = rows
        .map((m) => TransactionModel.fromMap(Map<String, dynamic>.from(m)))
        .toList();

    // Lọc tìm kiếm theo ghi chú hoặc tên danh mục (không phân biệt hoa thường)
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.trim().toLowerCase();
      list = list.where((tx) {
        final noteMatch = (tx.note ?? '').toLowerCase().contains(q);
        final catMatch = (tx.categoryName ?? '').toLowerCase().contains(q);
        return noteMatch || catMatch;
      }).toList();
    }

    return list;
  }

  /// Lấy n giao dịch gần nhất cho Dashboard
  Future<List<TransactionModel>> getRecentTransactions(
    String userId, {
    int limit = 5,
  }) async {
    final List<dynamic> rows = await _client
        .from('transactions')
        .select('*, categories(name, icon, color)')
        .eq('user_id', userId)
        .order('transaction_date', ascending: false)
        .limit(limit);

    return rows
        .map((m) => TransactionModel.fromMap(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// Lấy chi tiết 1 giao dịch
  Future<TransactionModel?> getTransactionById(int id, String userId) async {
    final data = await _client
        .from('transactions')
        .select('*, categories(name, icon, color)')
        .eq('id', id)
        .eq('user_id', userId)
        .maybeSingle();

    if (data == null) return null;
    return TransactionModel.fromMap(data);
  }

  /// Thêm giao dịch mới
  Future<TransactionModel> addTransaction(TransactionModel tx) async {
    if (tx.amount <= 0) {
      throw Exception('Số tiền giao dịch phải lớn hơn 0.');
    }

    final inserted = await _client
        .from('transactions')
        .insert({
          'user_id': tx.userId,
          'category_id': tx.categoryId,
          'type': tx.type,
          'amount': tx.amount,
          'note': tx.note,
          'transaction_date': tx.transactionDate,
        })
        .select('*, categories(name, icon, color)')
        .single();

    return TransactionModel.fromMap(inserted);
  }

  /// Cập nhật giao dịch
  Future<void> updateTransaction(TransactionModel tx) async {
    if (tx.id == null) {
      throw Exception('Không tìm thấy mã giao dịch.');
    }
    if (tx.amount <= 0) {
      throw Exception('Số tiền giao dịch phải lớn hơn 0.');
    }

    await _client
        .from('transactions')
        .update({
          'category_id': tx.categoryId,
          'type': tx.type,
          'amount': tx.amount,
          'note': tx.note,
          'transaction_date': tx.transactionDate,
        })
        .eq('id', tx.id!)
        .eq('user_id', tx.userId);
  }

  /// Xóa giao dịch
  Future<void> deleteTransaction(int id, String userId) async {
    await _client
        .from('transactions')
        .delete()
        .eq('id', id)
        .eq('user_id', userId);
  }

  /// Tính tổng số dư hiện tại (Tổng thu - Tổng chi tích lũy từ trước tới nay)
  Future<int> getTotalBalance(String userId) async {
    final List<dynamic> rows = await _client
        .from('transactions')
        .select('type, amount')
        .eq('user_id', userId);

    int income = 0;
    int expense = 0;
    for (final row in rows) {
      final amt = (row['amount'] as num?)?.toInt() ?? 0;
      if (row['type'] == AppConstants.typeIncome) {
        income += amt;
      } else {
        expense += amt;
      }
    }
    return income - expense;
  }

  /// Thống kê tổng quan tháng (Thu nhập, Chi tiêu, Còn lại)
  Future<Map<String, int>> getMonthlySummary(
    String userId,
    int month,
    int year,
  ) async {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0, 23, 59, 59);

    final List<dynamic> rows = await _client
        .from('transactions')
        .select('type, amount')
        .eq('user_id', userId)
        .gte('transaction_date', start.toIso8601String())
        .lte('transaction_date', end.toIso8601String());

    int income = 0;
    int expense = 0;
    for (final row in rows) {
      final amt = (row['amount'] as num?)?.toInt() ?? 0;
      if (row['type'] == AppConstants.typeIncome) {
        income += amt;
      } else {
        expense += amt;
      }
    }

    return {
      'income': income,
      'expense': expense,
      'remaining': income - expense,
    };
  }

  /// Lấy tổng chi tiêu phân nhóm theo danh mục trong khoảng thời gian (PieChart)
  Future<List<Map<String, dynamic>>> getCategorySpendingSummary(
    String userId, {
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);

    final List<dynamic> rows = await _client
        .from('transactions')
        .select('category_id, amount, categories(name, icon, color)')
        .eq('user_id', userId)
        .eq('type', AppConstants.typeExpense)
        .gte('transaction_date', start.toIso8601String())
        .lte('transaction_date', end.toIso8601String());

    final Map<int, Map<String, dynamic>> grouped = {};
    for (final row in rows) {
      final catId = (row['category_id'] as num?)?.toInt() ?? 0;
      final amt = (row['amount'] as num?)?.toInt() ?? 0;
      final cat = row['categories'] as Map<String, dynamic>?;

      if (!grouped.containsKey(catId)) {
        grouped[catId] = {
          'category_id': catId,
          'category_name': cat?['name'] as String? ?? 'Khác',
          'category_icon': cat?['icon'] as String? ?? 'category',
          'category_color': cat?['color'] as String? ?? '#6C5CE7',
          'total_amount': 0,
        };
      }
      grouped[catId]!['total_amount'] =
          (grouped[catId]!['total_amount'] as int) + amt;
    }

    final result = grouped.values.toList();
    result.sort(
      (a, b) => (b['total_amount'] as int).compareTo(a['total_amount'] as int),
    );
    return result;
  }

  /// Lấy chi tiêu theo từng ngày trong tháng (LineChart biến động)
  Future<Map<int, int>> getDailySpendingInMonth(
    String userId,
    int month,
    int year,
  ) async {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0, 23, 59, 59);

    final List<dynamic> rows = await _client
        .from('transactions')
        .select('amount, transaction_date')
        .eq('user_id', userId)
        .eq('type', AppConstants.typeExpense)
        .gte('transaction_date', start.toIso8601String())
        .lte('transaction_date', end.toIso8601String());

    final map = <int, int>{};
    for (final row in rows) {
      final dt = DateTime.tryParse(row['transaction_date']?.toString() ?? '')?.toLocal();
      if (dt == null) continue;
      final amt = (row['amount'] as num?)?.toInt() ?? 0;
      map[dt.day] = (map[dt.day] ?? 0) + amt;
    }
    return map;
  }

  /// Lấy lịch sử thu và chi theo 12 tháng của năm (BarChart so sánh thu chi)
  Future<List<Map<String, dynamic>>> getMonthlyHistoryInYear(
    String userId,
    int year,
  ) async {
    final start = DateTime(year, 1, 1);
    final end = DateTime(year, 12, 31, 23, 59, 59);

    final List<dynamic> rows = await _client
        .from('transactions')
        .select('type, amount, transaction_date')
        .eq('user_id', userId)
        .gte('transaction_date', start.toIso8601String())
        .lte('transaction_date', end.toIso8601String());

    final List<Map<String, dynamic>> monthlyData = List.generate(
      12,
      (i) => {'month': i + 1, 'income': 0, 'expense': 0},
    );

    for (final row in rows) {
      final dt = DateTime.tryParse(row['transaction_date']?.toString() ?? '')?.toLocal();
      if (dt == null || dt.year != year) continue;
      final mIndex = dt.month - 1;
      final amt = (row['amount'] as num?)?.toInt() ?? 0;
      if (row['type'] == AppConstants.typeIncome) {
        monthlyData[mIndex]['income'] = (monthlyData[mIndex]['income'] as int) + amt;
      } else {
        monthlyData[mIndex]['expense'] = (monthlyData[mIndex]['expense'] as int) + amt;
      }
    }

    return monthlyData;
  }
}
