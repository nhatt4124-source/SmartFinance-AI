import 'package:flutter/material.dart';
import '../models/savings_contribution_model.dart';
import '../models/savings_goal_model.dart';
import '../repositories/savings_repository.dart';

class SavingsProvider extends ChangeNotifier {
  final SavingsRepository _savingsRepo;

  SavingsProvider({SavingsRepository? savingsRepo})
      : _savingsRepo = savingsRepo ?? SavingsRepository();

  List<SavingsGoalModel> _goals = [];
  final Map<int, List<SavingsContributionModel>> _contributionsMap = {};

  bool _isLoading = false;
  String? _errorMessage;

  List<SavingsGoalModel> get goals => _goals;
  List<SavingsGoalModel> get inProgressGoals =>
      _goals.where((g) => !g.isCompleted).toList();
  List<SavingsGoalModel> get completedGoals =>
      _goals.where((g) => g.isCompleted).toList();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<SavingsContributionModel> getContributionsForGoal(int goalId) {
    return _contributionsMap[goalId] ?? [];
  }

  Future<void> loadGoals(int userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _goals = await _savingsRepo.getGoals(userId);
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addGoal(SavingsGoalModel goal) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newGoal = await _savingsRepo.addGoal(goal);
      _goals.add(newGoal);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateGoal(SavingsGoalModel goal) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _savingsRepo.updateGoal(goal);
      final index = _goals.indexWhere((g) => g.id == goal.id);
      if (index != -1) {
        _goals[index] = goal;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteGoal(int goalId, int userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _savingsRepo.deleteGoal(goalId, userId);
      _goals.removeWhere((g) => g.id == goalId);
      _contributionsMap.remove(goalId);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> addContribution({
    required int goalId,
    required int userId,
    required int amount,
    required String date,
    String? note,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _savingsRepo.addContribution(
        goalId: goalId,
        userId: userId,
        amount: amount,
        date: date,
        note: note,
      );
      // Tải lại goals và contributions
      await loadGoals(userId);
      await loadContributions(goalId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadContributions(int goalId) async {
    try {
      final list = await _savingsRepo.getContributions(goalId);
      _contributionsMap[goalId] = list;
      notifyListeners();
    } catch (_) {}
  }
}

