import '../core/constants/app_constants.dart';
import '../core/database/database_helper.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  final DatabaseHelper _dbHelper;

  TransactionRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Lấy danh sách giao dịch có join thông tin danh mục, hỗ trợ đầy đủ bộ lọc
  Future<List<TransactionModel>> getTransactions(
    int userId, {
    String? type,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
    String orderBy = 'transaction_date DESC, id DESC',
  }) async {
    final db = await _dbHelper.database;

    String query = '''
      SELECT 
        t.id, t.user_id, t.category_id, t.type, t.amount, t.note, 
        t.transaction_date, t.created_at,
        c.name AS category_name,
        c.icon AS category_icon,
        c.color AS category_color
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE t.user_id = ?
    ''';

    List<dynamic> args = [userId];

    if (type != null && type.isNotEmpty && type != 'all') {
      query += ' AND t.type = ?';
      args.add(type);
    }

    if (categoryId != null) {
      query += ' AND t.category_id = ?';
      args.add(categoryId);
    }

    if (startDate != null) {
      query += ' AND DATE(t.transaction_date) >= DATE(?)';
      args.add(startDate.toIso8601String().substring(0, 10));
    }

    if (endDate != null) {
      query += ' AND DATE(t.transaction_date) <= DATE(?)';
      args.add(endDate.toIso8601String().substring(0, 10));
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      query += ' AND (t.note LIKE ? OR c.name LIKE ?)';
      final pattern = '%${searchQuery.trim()}%';
      args.add(pattern);
      args.add(pattern);
    }

    query += ' ORDER BY t.$orderBy';

    final results = await db.rawQuery(query, args);
    return results.map((m) => TransactionModel.fromMap(m)).toList();
  }

  /// Lấy n giao dịch gần nhất cho Dashboard
  Future<List<TransactionModel>> getRecentTransactions(int userId, {int limit = 5}) async {
    final db = await _dbHelper.database;
    final query = '''
      SELECT 
        t.id, t.user_id, t.category_id, t.type, t.amount, t.note, 
        t.transaction_date, t.created_at,
        c.name AS category_name,
        c.icon AS category_icon,
        c.color AS category_color
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE t.user_id = ?
      ORDER BY t.transaction_date DESC, t.id DESC
      LIMIT ?
    ''';

    final results = await db.rawQuery(query, [userId, limit]);
    return results.map((m) => TransactionModel.fromMap(m)).toList();
  }

  /// Lấy chi tiết 1 giao dịch
  Future<TransactionModel?> getTransactionById(int id, int userId) async {
    final db = await _dbHelper.database;
    final query = '''
      SELECT 
        t.id, t.user_id, t.category_id, t.type, t.amount, t.note, 
        t.transaction_date, t.created_at,
        c.name AS category_name,
        c.icon AS category_icon,
        c.color AS category_color
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE t.id = ? AND t.user_id = ?
      LIMIT 1
    ''';

    final results = await db.rawQuery(query, [id, userId]);
    if (results.isEmpty) return null;
    return TransactionModel.fromMap(results.first);
  }

  /// Thêm giao dịch mới
  Future<TransactionModel> addTransaction(TransactionModel tx) async {
    if (tx.amount <= 0) {
      throw Exception('Số tiền giao dịch phải lớn hơn 0.');
    }

    final db = await _dbHelper.database;
    final id = await db.insert('transactions', tx.toMap());
    return tx.copyWith(id: id);
  }

  /// Cập nhật giao dịch
  Future<void> updateTransaction(TransactionModel tx) async {
    if (tx.id == null) {
      throw Exception('Không tìm thấy mã giao dịch.');
    }
    if (tx.amount <= 0) {
      throw Exception('Số tiền giao dịch phải lớn hơn 0.');
    }

    final db = await _dbHelper.database;
    final rows = await db.update(
      'transactions',
      tx.toMap(),
      where: 'id = ? AND user_id = ?',
      whereArgs: [tx.id, tx.userId],
    );

    if (rows == 0) {
      throw Exception('Giao dịch không tồn tại hoặc bạn không có quyền sửa.');
    }
  }

  /// Xóa giao dịch
  Future<void> deleteTransaction(int id, int userId) async {
    final db = await _dbHelper.database;
    final rows = await db.delete(
      'transactions',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );

    if (rows == 0) {
      throw Exception('Giao dịch không tồn tại hoặc bạn không có quyền xóa.');
    }
  }

  /// Tính tổng số dư hiện tại (Tổng thu - Tổng chi tích lũy từ trước tới nay)
  Future<int> getTotalBalance(int userId) async {
    final db = await _dbHelper.database;
    final incomeResult = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE user_id = ? AND type = ?',
      [userId, AppConstants.typeIncome],
    );
    final expenseResult = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE user_id = ? AND type = ?',
      [userId, AppConstants.typeExpense],
    );

    final income = incomeResult.first['total'] as int? ?? 0;
    final expense = expenseResult.first['total'] as int? ?? 0;
    return income - expense;
  }

  /// Thống kê tổng quan tháng (Thu nhập, Chi tiêu, Còn lại)
  Future<Map<String, int>> getMonthlySummary(int userId, int month, int year) async {
    final db = await _dbHelper.database;
    final monthStr = month.toString().padLeft(2, '0');
    final pattern = '$year-$monthStr%';

    final incomeResult = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE user_id = ? AND type = ? AND transaction_date LIKE ?',
      [userId, AppConstants.typeIncome, pattern],
    );
    final expenseResult = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE user_id = ? AND type = ? AND transaction_date LIKE ?',
      [userId, AppConstants.typeExpense, pattern],
    );

    final income = incomeResult.first['total'] as int? ?? 0;
    final expense = expenseResult.first['total'] as int? ?? 0;

    return {
      'income': income,
      'expense': expense,
      'remaining': income - expense,
    };
  }

  /// Lấy tổng chi tiêu phân nhóm theo danh mục trong một khoảng thời gian (dùng cho PieChart)
  Future<List<Map<String, dynamic>>> getCategorySpendingSummary(
    int userId, {
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await _dbHelper.database;
    final startStr = startDate.toIso8601String().substring(0, 10);
    final endStr = endDate.toIso8601String().substring(0, 10);

    final query = '''
      SELECT 
        c.id as category_id,
        c.name as category_name,
        c.icon as category_icon,
        c.color as category_color,
        COALESCE(SUM(t.amount), 0) as total_amount
      FROM transactions t
      JOIN categories c ON t.category_id = c.id
      WHERE t.user_id = ? 
        AND t.type = ?
        AND DATE(t.transaction_date) >= DATE(?)
        AND DATE(t.transaction_date) <= DATE(?)
      GROUP BY c.id
      ORDER BY total_amount DESC
    ''';

    return await db.rawQuery(query, [userId, AppConstants.typeExpense, startStr, endStr]);
  }

  /// Lấy chi tiêu theo từng ngày trong tháng (dùng cho LineChart / BarChart biến động)
  Future<Map<int, int>> getDailySpendingInMonth(int userId, int month, int year) async {
    final db = await _dbHelper.database;
    final monthStr = month.toString().padLeft(2, '0');
    final pattern = '$year-$monthStr%';

    final query = '''
      SELECT 
        CAST(SUBSTR(transaction_date, 9, 2) AS INTEGER) as day,
        SUM(amount) as daily_total
      FROM transactions
      WHERE user_id = ? AND type = ? AND transaction_date LIKE ?
      GROUP BY day
      ORDER BY day ASC
    ''';

    final results = await db.rawQuery(query, [userId, AppConstants.typeExpense, pattern]);
    final map = <int, int>{};
    for (final row in results) {
      final day = row['day'] as int;
      final total = row['daily_total'] as int;
      map[day] = total;
    }
    return map;
  }

  /// Lấy lịch sử thu và chi theo 12 tháng của năm (dùng cho BarChart so sánh thu chi)
  Future<List<Map<String, dynamic>>> getMonthlyHistoryInYear(int userId, int year) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> monthlyData = [];

    for (int m = 1; m <= 12; m++) {
      final monthStr = m.toString().padLeft(2, '0');
      final pattern = '$year-$monthStr%';

      final incRes = await db.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE user_id = ? AND type = ? AND transaction_date LIKE ?',
        [userId, AppConstants.typeIncome, pattern],
      );
      final expRes = await db.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE user_id = ? AND type = ? AND transaction_date LIKE ?',
        [userId, AppConstants.typeExpense, pattern],
      );

      monthlyData.add({
        'month': m,
        'income': incRes.first['total'] as int? ?? 0,
        'expense': expRes.first['total'] as int? ?? 0,
      });
    }

    return monthlyData;
  }
}
