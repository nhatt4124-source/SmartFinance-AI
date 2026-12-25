import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance_ai/models/budget_model.dart';
import 'package:smartfinance_ai/models/savings_goal_model.dart';
import 'package:smartfinance_ai/models/transaction_model.dart';

void main() {
  group('Models Business Logic Tests', () {
    test('BudgetModel calculations', () {
      final budget = BudgetModel(
        userId: 'user-uuid-1',
        categoryId: 1,
        amount: 5000000,
        spentAmount: 4200000, // 84%
        month: 11,
        year: 2026,
      );

      expect(budget.remainingAmount, equals(800000));
      expect(budget.percentSpent, closeTo(0.84, 0.001));
      expect(budget.percentSpentInt, equals(84));
      expect(budget.isWarning, isTrue);
      expect(budget.isExceeded, isFalse);
    });

    test('SavingsGoalModel progress and completion logic', () {
      final goal = SavingsGoalModel(
        userId: 'user-uuid-1',
        name: 'Mua xe máy',
        targetAmount: 30000000,
        savedAmount: 18000000, // 60%
        startDate: '2026-01-01',
        deadline: '2026-12-31',
      );

      expect(goal.remainingAmount, equals(12000000));
      expect(goal.progressPercent, closeTo(0.60, 0.001));
      expect(goal.progressPercentInt, equals(60));
      expect(goal.isCompleted, isFalse);

      final completedGoal = goal.copyWith(savedAmount: 30000000);
      expect(completedGoal.isCompleted, isTrue);
      expect(completedGoal.remainingAmount, equals(0));
    });

    test('TransactionModel type checks', () {
      final incomeTx = TransactionModel(
        userId: 'user-uuid-1',
        categoryId: 1,
        type: 'income',
        amount: 15000000,
        transactionDate: '2026-11-05 10:00:00',
        createdAt: '2026-11-05 10:00:00',
      );

      expect(incomeTx.isIncome, isTrue);
      expect(incomeTx.isExpense, isFalse);
    });
  });
}

