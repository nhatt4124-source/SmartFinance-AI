import '../core/constants/app_constants.dart';
import '../core/database/database_helper.dart';
import '../models/budget_model.dart';

class BudgetRepository {
  final DatabaseHelper _dbHelper;

  BudgetRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Lấy danh sách ngân sách trong tháng, tự động tính spent_amount từ transactions thực tế
  Future<List<BudgetModel>> getBudgets(int userId, int month, int year) async {
    final db = await _dbHelper.database;
    final monthStr = month.toString().padLeft(2, '0');
    final pattern = '$year-$monthStr%';

    final query = '''
      SELECT 
        b.id, b.user_id, b.category_id, b.amount, b.month, b.year,
        c.name AS category_name,
        c.icon AS category_icon,
        c.color AS category_color,
        (
          SELECT COALESCE(SUM(t.amount), 0)
          FROM transactions t
          WHERE t.user_id = b.user_id 
            AND t.category_id = b.category_id 
            AND t.type = ? 
            AND t.transaction_date LIKE ?
        ) AS spent_amount
      FROM budgets b
      JOIN categories c ON b.category_id = c.id
      WHERE b.user_id = ? AND b.month = ? AND b.year = ?
      ORDER BY (CAST(spent_amount AS REAL) / b.amount) DESC
    ''';

    final results = await db.rawQuery(query, [
      AppConstants.typeExpense,
      pattern,
      userId,
      month,
      year,
    ]);

    return results.map((m) => BudgetModel.fromMap(m)).toList();
  }

  /// Thêm hoặc Cập nhật ngân sách cho một danh mục trong tháng (Upsert)
  Future<BudgetModel> saveBudget(BudgetModel budget) async {
    if (budget.amount <= 0) {
      throw Exception('Hạn mức ngân sách phải lớn hơn 0.');
    }

    final db = await _dbHelper.database;

    // Kiểm tra xem đã có ngân sách cho category này trong tháng/năm chưa
    final existing = await db.query(
      'budgets',
      where: 'user_id = ? AND category_id = ? AND month = ? AND year = ?',
      whereArgs: [budget.userId, budget.categoryId, budget.month, budget.year],
      limit: 1,
    );

    int id;
    if (existing.isNotEmpty) {
      id = existing.first['id'] as int;
      await db.update(
        'budgets',
        {'amount': budget.amount},
        where: 'id = ?',
        whereArgs: [id],
      );
    } else {
      id = await db.insert('budgets', budget.toMap());
    }

    return budget.copyWith(id: id);
  }

  /// Xóa ngân sách
  Future<void> deleteBudget(int id, int userId) async {
    final db = await _dbHelper.database;
    final rows = await db.delete(
      'budgets',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
    if (rows == 0) {
      throw Exception('Không tìm thấy ngân sách để xóa.');
    }
  }

  /// Lấy tổng ngân sách và tổng đã chi trong tháng
  Future<Map<String, int>> getOverallBudgetProgress(int userId, int month, int year) async {
    final budgets = await getBudgets(userId, month, year);
    int totalBudget = 0;
    int totalSpent = 0;

    for (final b in budgets) {
      totalBudget += b.amount;
      totalSpent += b.spentAmount;
    }

    return {
      'total_budget': totalBudget,
      'total_spent': totalSpent,
      'remaining': totalBudget - totalSpent,
    };
  }

  /// Lấy các cảnh báo ngân sách (đã chi >= 80% hoặc vượt >= 100%)
  Future<List<BudgetModel>> getBudgetAlerts(int userId, int month, int year) async {
    final budgets = await getBudgets(userId, month, year);
    return budgets.where((b) => b.isWarning || b.isExceeded).toList();
  }
}
