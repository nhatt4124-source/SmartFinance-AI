import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance_ai/models/ai_insight_model.dart';
import 'package:smartfinance_ai/models/budget_model.dart';
import 'package:smartfinance_ai/services/smart_finance_ai_engine.dart';

void main() {
  group('SmartFinanceAIEngine Tests', () {
    test('forecastExpense calculates burn rate and projects month-end spending correctly', () {
      // Đã chi 3.000.000 VNĐ vào ngày thứ 15 trong tháng có 30 ngày -> trung bình 200k/ngày -> cuối tháng 6.000.000 VNĐ
      final insight = SmartFinanceAIEngine.forecastExpense(
        currentExpense: 3000000,
        monthlyIncome: 10000000,
        totalBudget: 5000000,
        currentDay: 15,
        daysInMonth: 30,
      );

      expect(insight, isNotNull);
      expect(insight!.type, equals(InsightType.expenseForecast));
      // Vì dự báo 6 triệu vượt quá ngân sách 5 triệu -> severity phải là danger
      expect(insight.severity, equals(InsightSeverity.danger));
      expect(insight.metricValue, contains('6.000.000'));
    });

    test('detectAnomalies flags categories with >= 25% spending increase over previous month', () {
      final currentSpendings = {
        'Ăn uống': 4000000, // Tăng từ 2.000.000 (+100%) -> Anomaly!
        'Di chuyển': 500000, // Trước là 480.000 (+4%) -> Không bất thường
      };

      final previousSpendings = {
        'Ăn uống': 2000000,
        'Di chuyển': 480000,
      };

      final anomalies = SmartFinanceAIEngine.detectAnomalies(
        currentMonthSpending: currentSpendings,
        previousMonthSpending: previousSpendings,
      );

      expect(anomalies.length, 1);
      expect(anomalies.first.categoryName, equals('Ăn uống'));
      expect(anomalies.first.type, equals(InsightType.anomalyAlert));
      expect(anomalies.first.metricValue, contains('+100%'));
    });

    test('checkBudgetAlerts warns when budget usage is >= 80% and signals danger when >= 100%', () {
      final budgets = [
        BudgetModel(
          id: 1,
          userId: 'user-uuid-1',
          categoryId: 1,
          categoryName: 'Ăn uống',
          amount: 2000000,
          spentAmount: 1600000, // 80%
          month: 11,
          year: 2026,
        ),
        BudgetModel(
          id: 2,
          userId: 'user-uuid-1',
          categoryId: 2,
          categoryName: 'Mua sắm',
          amount: 1000000,
          spentAmount: 1100000, // 110% (Vượt)
          month: 11,
          year: 2026,
        ),
        BudgetModel(
          id: 3,
          userId: 'user-uuid-1',
          categoryId: 3,
          categoryName: 'Di chuyển',
          amount: 1000000,
          spentAmount: 500000, // 50% (An toàn)
          month: 11,
          year: 2026,
        ),
      ];

      final alerts = SmartFinanceAIEngine.checkBudgetAlerts(budgets);
      expect(alerts.length, 2);

      final foodAlert = alerts.firstWhere((a) => a.categoryName == 'Ăn uống');
      expect(foodAlert.severity, equals(InsightSeverity.warning));
      expect(foodAlert.message, contains('80%'));

      final shoppingAlert = alerts.firstWhere((a) => a.categoryName == 'Mua sắm');
      expect(shoppingAlert.severity, equals(InsightSeverity.danger));
      expect(shoppingAlert.message, contains('110%'));
    });

    test('calculateHealthScore returns disciplined score and status', () {
      // Chi tiêu 10 triệu trên thu nhập 20 triệu (50% thu nhập) -> Tiết kiệm 50% -> Điểm cao
      final goodHealth = SmartFinanceAIEngine.calculateHealthScore(
        income: 20000000,
        expense: 10000000,
        totalSaved: 5000000,
      );
      expect(goodHealth.score, greaterThanOrEqualTo(80));
      expect(goodHealth.status, equals('Rất tốt'));

      // Chi tiêu 22 triệu trên thu nhập 20 triệu (bội chi) -> Điểm thấp, báo động
      final badHealth = SmartFinanceAIEngine.calculateHealthScore(
        income: 20000000,
        expense: 22000000,
        totalSaved: 0,
      );
      expect(badHealth.score, lessThan(60));
      expect(badHealth.status, equals('Báo động'));
    });
  });
}

