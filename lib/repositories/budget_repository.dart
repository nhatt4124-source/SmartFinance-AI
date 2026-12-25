import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_constants.dart';
import '../models/budget_model.dart';

class BudgetRepository {
  SupabaseClient get _client => Supabase.instance.client;

  /// Lấy danh sách ngân sách trong tháng, tự động tính spent_amount từ transactions thực tế
  Future<List<BudgetModel>> getBudgets(
    String userId,
    int month,
    int year,
  ) async {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0, 23, 59, 59);

    // Chạy song song 2 truy vấn: danh sách ngân sách & chi tiêu tháng
    final results = await Future.wait([
      _client
          .from('budgets')
          .select('*, categories(name, icon, color)')
          .eq('user_id', userId)
          .eq('month', month)
          .eq('year', year),
      _client
          .from('transactions')
          .select('category_id, amount')
          .eq('user_id', userId)
          .eq('type', AppConstants.typeExpense)
          .gte('transaction_date', start.toIso8601String())
          .lte('transaction_date', end.toIso8601String()),
    ]);

    final List<dynamic> budgetRows = results[0] as List<dynamic>;
    final List<dynamic> txRows = results[1] as List<dynamic>;

    // Tổng hợp chi tiêu theo từng category_id
    final Map<int, int> spentByCat = {};
    for (final tx in txRows) {
      final catId = (tx['category_id'] as num?)?.toInt() ?? 0;
      final amt = (tx['amount'] as num?)?.toInt() ?? 0;
      spentByCat[catId] = (spentByCat[catId] ?? 0) + amt;
    }

    final budgets = budgetRows.map((row) {
      final map = Map<String, dynamic>.from(row);
      final catId = (map['category_id'] as num?)?.toInt() ?? 0;
      map['spent_amount'] = spentByCat[catId] ?? 0;
      return BudgetModel.fromMap(map);
    }).toList();

    // Sắp xếp danh mục có tỷ lệ chi cao nhất lên đầu
    budgets.sort((a, b) => b.percentSpent.compareTo(a.percentSpent));
    return budgets;
  }

  /// Thêm hoặc Cập nhật ngân sách cho một danh mục trong tháng (Upsert)
  Future<BudgetModel> saveBudget(BudgetModel budget) async {
    if (budget.amount <= 0) {
      throw Exception('Hạn mức ngân sách phải lớn hơn 0.');
    }

    final saved = await _client
        .from('budgets')
        .upsert(
          {
            'user_id': budget.userId,
            'category_id': budget.categoryId,
            'amount': budget.amount,
            'month': budget.month,
            'year': budget.year,
          },
          onConflict: 'user_id,category_id,month,year',
        )
        .select('*, categories(name, icon, color)')
        .single();

    return BudgetModel.fromMap(saved);
  }

  /// Xóa ngân sách
  Future<void> deleteBudget(int id, String userId) async {
    await _client
        .from('budgets')
        .delete()
        .eq('id', id)
        .eq('user_id', userId);
  }

  /// Lấy tổng ngân sách và tổng đã chi trong tháng
  Future<Map<String, int>> getOverallBudgetProgress(
    String userId,
    int month,
    int year,
  ) async {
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
  Future<List<BudgetModel>> getBudgetAlerts(
    String userId,
    int month,
    int year,
  ) async {
    final budgets = await getBudgets(userId, month, year);
    return budgets.where((b) => b.isWarning || b.isExceeded).toList();
  }
}
