import 'package:flutter/material.dart';
import '../models/budget_model.dart';
import '../repositories/budget_repository.dart';

class BudgetProvider extends ChangeNotifier {
  final BudgetRepository _budgetRepo;

  BudgetProvider({BudgetRepository? budgetRepo})
      : _budgetRepo = budgetRepo ?? BudgetRepository();

  List<BudgetModel> _budgets = [];
  List<BudgetModel> _budgetAlerts = [];
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  int _totalBudget = 0;
  int _totalSpent = 0;

  bool _isLoading = false;
  String? _errorMessage;

  List<BudgetModel> get budgets => _budgets;
  List<BudgetModel> get budgetAlerts => _budgetAlerts;
  int get selectedMonth => _selectedMonth;
  int get selectedYear => _selectedYear;
  int get totalBudget => _totalBudget;
  int get totalSpent => _totalSpent;
  int get totalRemaining => _totalBudget - _totalSpent;
  double get overallPercent => _totalBudget > 0 ? (_totalSpent / _totalBudget) : 0.0;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadBudgets(String userId, {int? month, int? year}) async {
    if (month != null) _selectedMonth = month;
    if (year != null) _selectedYear = year;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _budgets = await _budgetRepo.getBudgets(userId, _selectedMonth, _selectedYear);
      _budgetAlerts = _budgets.where((b) => b.isWarning || b.isExceeded).toList();

      int bSum = 0;
      int sSum = 0;
      for (final b in _budgets) {
        bSum += b.amount;
        sSum += b.spentAmount;
      }
      _totalBudget = bSum;
      _totalSpent = sSum;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> saveBudget(BudgetModel budget) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _budgetRepo.saveBudget(budget);
      await loadBudgets(budget.userId, month: budget.month, year: budget.year);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteBudget(int id, String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _budgetRepo.deleteBudget(id, userId);
      await loadBudgets(userId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void changeMonth(String userId, int month, int year) {
    _selectedMonth = month;
    _selectedYear = year;
    loadBudgets(userId, month: month, year: year);
  }
}
