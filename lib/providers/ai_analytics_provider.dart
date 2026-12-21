import 'package:flutter/material.dart';
import '../models/ai_insight_model.dart';
import '../repositories/budget_repository.dart';
import '../repositories/transaction_repository.dart';
import '../services/smart_finance_ai_engine.dart';

class AIAnalyticsProvider extends ChangeNotifier {
  final TransactionRepository _txRepo;
  final BudgetRepository _budgetRepo;

  AIAnalyticsProvider({
    TransactionRepository? txRepo,
    BudgetRepository? budgetRepo,
  })  : _txRepo = txRepo ?? TransactionRepository(),
        _budgetRepo = budgetRepo ?? BudgetRepository();

  List<AIInsightModel> _insights = [];
  FinancialHealthResult? _healthScore;

  List<Map<String, dynamic>> _categorySpendings = [];
  Map<int, int> _dailySpendings = {};
  List<Map<String, dynamic>> _monthlyHistory = [];

  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  int _periodIncome = 0;
  int _periodExpense = 0;

  bool _isLoading = false;
  String? _errorMessage;

  List<AIInsightModel> get insights => _insights;
  FinancialHealthResult? get healthScore => _healthScore;
  List<Map<String, dynamic>> get categorySpendings => _categorySpendings;
  Map<int, int> get dailySpendings => _dailySpendings;
  List<Map<String, dynamic>> get monthlyHistory => _monthlyHistory;

  int get selectedMonth => _selectedMonth;
  int get selectedYear => _selectedYear;
  int get periodIncome => _periodIncome;
  int get periodExpense => _periodExpense;
  int get periodNet => _periodIncome - _periodExpense;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Chạy toàn bộ phân tích tài chính AI thông minh cho một tháng cụ thể
  Future<void> loadAnalytics(int userId, {int? month, int? year}) async {
    if (month != null) _selectedMonth = month;
    if (year != null) _selectedYear = year;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final startDate = DateTime(_selectedYear, _selectedMonth, 1);
      final daysInMonth = DateTime(_selectedYear, _selectedMonth + 1, 0).day;
      final endDate = DateTime(_selectedYear, _selectedMonth, daysInMonth, 23, 59, 59);

      // 1. Tóm tắt thu chi tháng này
      final summary = await _txRepo.getMonthlySummary(userId, _selectedMonth, _selectedYear);
      _periodIncome = summary['income'] ?? 0;
      _periodExpense = summary['expense'] ?? 0;

      // 2. Chi tiêu theo danh mục tháng này (dùng cho PieChart & AI)
      _categorySpendings = await _txRepo.getCategorySpendingSummary(
        userId,
        startDate: startDate,
        endDate: endDate,
      );

      // 3. Biến động chi tiêu theo ngày (dùng cho LineChart)
      _dailySpendings = await _txRepo.getDailySpendingInMonth(userId, _selectedMonth, _selectedYear);

      // 4. Lịch sử 12 tháng của năm (dùng cho BarChart)
      _monthlyHistory = await _txRepo.getMonthlyHistoryInYear(userId, _selectedYear);

      // 5. Lấy danh sách ngân sách tháng
      final budgets = await _budgetRepo.getBudgets(userId, _selectedMonth, _selectedYear);
      int totalBudget = 0;
      for (final b in budgets) {
        totalBudget += b.amount;
      }

      // 6. Lấy chi tiêu tháng trước để phát hiện bất thường (Anomaly Detection)
      final prevMonth = _selectedMonth == 1 ? 12 : _selectedMonth - 1;
      final prevYear = _selectedMonth == 1 ? _selectedYear - 1 : _selectedYear;
      final prevStartDate = DateTime(prevYear, prevMonth, 1);
      final prevDaysInMonth = DateTime(prevYear, prevMonth + 1, 0).day;
      final prevEndDate = DateTime(prevYear, prevMonth, prevDaysInMonth, 23, 59, 59);

      final prevCategorySpendings = await _txRepo.getCategorySpendingSummary(
        userId,
        startDate: prevStartDate,
        endDate: prevEndDate,
      );

      final Map<String, int> currCatMap = {};
      for (final c in _categorySpendings) {
        currCatMap[c['category_name'] as String] = c['total_amount'] as int;
      }

      final Map<String, int> prevCatMap = {};
      for (final c in prevCategorySpendings) {
        prevCatMap[c['category_name'] as String] = c['total_amount'] as int;
      }

      // Xác định ngày hiện tại trong tháng
      final currentDay = (_selectedMonth == now.month && _selectedYear == now.year)
          ? now.day
          : daysInMonth;

      // 7. Chạy SmartFinance AI Engine
      _insights = SmartFinanceAIEngine.runFullAnalysis(
        currentExpense: _periodExpense,
        monthlyIncome: _periodIncome,
        totalBudget: totalBudget,
        currentDay: currentDay,
        daysInMonth: daysInMonth,
        budgets: budgets,
        currentMonthCategories: currCatMap,
        previousMonthCategories: prevCatMap,
        categorySpendings: _categorySpendings,
      );

      // 8. Đánh giá điểm số sức khỏe tài chính
      _healthScore = SmartFinanceAIEngine.calculateHealthScore(
        income: _periodIncome,
        expense: _periodExpense,
        totalSaved: 0,
      );
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    }

    _isLoading = false;
    notifyListeners();
  }

  void changeMonth(int userId, int month, int year) {
    _selectedMonth = month;
    _selectedYear = year;
    loadAnalytics(userId, month: month, year: year);
  }
}
