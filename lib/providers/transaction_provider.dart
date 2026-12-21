import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';

class TransactionProvider extends ChangeNotifier {
  final TransactionRepository _txRepo;

  TransactionProvider({TransactionRepository? txRepo})
      : _txRepo = txRepo ?? TransactionRepository();

  List<TransactionModel> _transactions = [];
  List<TransactionModel> _recentTransactions = [];

  int _totalBalance = 0;
  int _monthlyIncome = 0;
  int _monthlyExpense = 0;
  int _monthlyRemaining = 0;

  bool _isLoading = false;
  String? _errorMessage;

  // Filters
  String _filterType = 'all'; // 'all' | 'income' | 'expense'
  int? _filterCategoryId;
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  String _searchQuery = '';
  String _orderBy = 'transaction_date DESC, id DESC';

  // Getters
  List<TransactionModel> get transactions => _transactions;
  List<TransactionModel> get recentTransactions => _recentTransactions;
  int get totalBalance => _totalBalance;
  int get monthlyIncome => _monthlyIncome;
  int get monthlyExpense => _monthlyExpense;
  int get monthlyRemaining => _monthlyRemaining;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get filterType => _filterType;
  int? get filterCategoryId => _filterCategoryId;
  DateTime? get filterStartDate => _filterStartDate;
  DateTime? get filterEndDate => _filterEndDate;
  String get searchQuery => _searchQuery;
  String get orderBy => _orderBy;

  /// Tải dữ liệu toàn diện (giao dịch, số dư, tóm tắt tháng)
  Future<void> loadDashboardData(int userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now();

      // 1. Lấy 5 giao dịch mới nhất
      _recentTransactions = await _txRepo.getRecentTransactions(userId, limit: 5);

      // 2. Tính tổng số dư thực tế
      _totalBalance = await _txRepo.getTotalBalance(userId);

      // 3. Tính tóm tắt thu chi tháng hiện tại
      final summary = await _txRepo.getMonthlySummary(userId, now.month, now.year);
      _monthlyIncome = summary['income'] ?? 0;
      _monthlyExpense = summary['expense'] ?? 0;
      _monthlyRemaining = summary['remaining'] ?? 0;

      // 4. Tải danh sách giao dịch theo bộ lọc
      await _loadFilteredTransactions(userId);
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Tải danh sách giao dịch theo các tiêu chí lọc
  Future<void> _loadFilteredTransactions(int userId) async {
    _transactions = await _txRepo.getTransactions(
      userId,
      type: _filterType,
      categoryId: _filterCategoryId,
      startDate: _filterStartDate,
      endDate: _filterEndDate,
      searchQuery: _searchQuery,
      orderBy: _orderBy,
    );
  }

  /// Áp dụng bộ lọc
  Future<void> setFilter({
    required int userId,
    String? type,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
    String? orderBy,
  }) async {
    if (type != null) _filterType = type;
    _filterCategoryId = categoryId;
    _filterStartDate = startDate;
    _filterEndDate = endDate;
    if (searchQuery != null) _searchQuery = searchQuery;
    if (orderBy != null) _orderBy = orderBy;

    _isLoading = true;
    notifyListeners();

    try {
      await _loadFilteredTransactions(userId);
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Đặt lại bộ lọc về mặc định
  Future<void> resetFilter(int userId) async {
    _filterType = 'all';
    _filterCategoryId = null;
    _filterStartDate = null;
    _filterEndDate = null;
    _searchQuery = '';
    _orderBy = 'transaction_date DESC, id DESC';
    await loadDashboardData(userId);
  }

  /// Thêm giao dịch mới và tự động cập nhật số dư
  Future<bool> addTransaction(TransactionModel tx) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _txRepo.addTransaction(tx);
      await loadDashboardData(tx.userId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Cập nhật giao dịch
  Future<bool> updateTransaction(TransactionModel tx) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _txRepo.updateTransaction(tx);
      await loadDashboardData(tx.userId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Xóa giao dịch
  Future<bool> deleteTransaction(int id, int userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _txRepo.deleteTransaction(id, userId);
      await loadDashboardData(userId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}

