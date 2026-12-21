import '../core/utils/currency_format.dart';
import '../models/ai_insight_model.dart';
import '../models/budget_model.dart';

class FinancialHealthResult {
  final int score; // 0 - 100
  final String status; // Rất tốt, Tốt, Cần cải thiện, Báo động
  final String description;
  final double expenseRatio; // Chi tiêu / Thu nhập
  final double savingsRatio; // Tiết kiệm / Thu nhập

  FinancialHealthResult({
    required this.score,
    required this.status,
    required this.description,
    required this.expenseRatio,
    required this.savingsRatio,
  });
}

class SmartFinanceAIEngine {
  /// Dự báo chi tiêu cuối tháng dựa trên số ngày đã qua và tốc độ chi tiêu thực tế
  static AIInsightModel? forecastExpense({
    required int currentExpense,
    required int monthlyIncome,
    required int totalBudget,
    required int currentDay,
    required int daysInMonth,
  }) {
    if (currentExpense <= 0 || currentDay <= 0) return null;

    final double dailyBurnRate = currentExpense / currentDay;
    final int projectedExpense = (dailyBurnRate * daysInMonth).round();

    String message;
    InsightSeverity severity;

    if (totalBudget > 0 && projectedExpense > totalBudget) {
      final overAmount = projectedExpense - totalBudget;
      final percentOver = ((overAmount / totalBudget) * 100).round();
      severity = InsightSeverity.danger;
      message = 'Với tốc độ chi tiêu hiện tại (${CurrencyFormat.formatVN(dailyBurnRate.round())}/ngày), '
          'tổng chi tiêu cuối tháng dự kiến đạt ${CurrencyFormat.formatVN(projectedExpense)}, '
          'vượt ngân sách tháng khoảng ${CurrencyFormat.formatVN(overAmount)} ($percentOver%).';
    } else if (monthlyIncome > 0 && projectedExpense > monthlyIncome) {
      final deficit = projectedExpense - monthlyIncome;
      severity = InsightSeverity.danger;
      message = 'Cảnh báo thâm hụt: Chi tiêu dự kiến cuối tháng (${CurrencyFormat.formatVN(projectedExpense)}) '
          'vượt quá thu nhập tháng (${CurrencyFormat.formatVN(monthlyIncome)}) khoảng ${CurrencyFormat.formatVN(deficit)}.';
    } else {
      severity = InsightSeverity.info;
      message = 'Với tốc độ chi tiêu hiện tại, dự kiến tổng chi tiêu cuối tháng của bạn sẽ khoảng ${CurrencyFormat.formatVN(projectedExpense)}. '
          'Bạn đang duy trì mức chi tiêu trong tầm kiểm soát.';
    }

    return AIInsightModel(
      type: InsightType.expenseForecast,
      title: 'Dự báo chi tiêu cuối tháng',
      message: message,
      severity: severity,
      metricValue: CurrencyFormat.formatVN(projectedExpense),
      suggestion: 'Hãy cân đối các khoản chi linh hoạt trong ${daysInMonth - currentDay} ngày còn lại của tháng.',
    );
  }

  /// Phát hiện danh mục có mức chi tiêu tăng bất thường so với tháng trước
  static List<AIInsightModel> detectAnomalies({
    required Map<String, int> currentMonthSpending,
    required Map<String, int> previousMonthSpending,
  }) {
    final List<AIInsightModel> insights = [];

    currentMonthSpending.forEach((categoryName, currentAmount) {
      final prevAmount = previousMonthSpending[categoryName] ?? 0;

      // Chỉ xét nếu chi tiêu tháng này trên 200.000 VNĐ để tránh cảnh báo số nhỏ
      if (currentAmount > 200000 && prevAmount > 0) {
        final double increaseRate = (currentAmount - prevAmount) / prevAmount;

        if (increaseRate >= 0.25) {
          // Tăng trên 25%
          final percent = (increaseRate * 100).round();
          final diff = currentAmount - prevAmount;

          insights.add(AIInsightModel(
            type: InsightType.anomalyAlert,
            title: 'Chi tiêu $categoryName tăng cao',
            message: 'Chi tiêu cho "$categoryName" tháng này đã tăng $percent% '
                '(+${CurrencyFormat.formatVN(diff)}) so với cùng kỳ tháng trước.',
            severity: percent >= 50 ? InsightSeverity.danger : InsightSeverity.warning,
            categoryName: categoryName,
            metricValue: '+$percent%',
            suggestion: 'Bạn nên rà soát lại các hóa đơn trong danh mục này để tránh lãng phí.',
          ));
        }
      }
    });

    return insights;
  }

  /// Cảnh báo ngân sách các danh mục đã dùng >= 80% hoặc vượt 100%
  static List<AIInsightModel> checkBudgetAlerts(List<BudgetModel> budgets) {
    final List<AIInsightModel> alerts = [];

    for (final b in budgets) {
      if (b.isExceeded) {
        alerts.add(AIInsightModel(
          type: InsightType.budgetWarning,
          title: 'Đã vượt ngân sách: ${b.categoryName ?? "Danh mục"}',
          message: 'Bạn đã chi ${CurrencyFormat.formatVN(b.spentAmount)} / ${CurrencyFormat.formatVN(b.amount)}, '
              'vượt ngân sách ${b.percentSpentInt}%!',
          severity: InsightSeverity.danger,
          categoryName: b.categoryName,
          metricValue: '${b.percentSpentInt}%',
          suggestion: 'Hãy dừng các khoản chi tiêu không bắt buộc cho danh mục này.',
        ));
      } else if (b.isWarning) {
        alerts.add(AIInsightModel(
          type: InsightType.budgetWarning,
          title: 'Cảnh báo ngân sách: ${b.categoryName ?? "Danh mục"}',
          message: 'Bạn đã sử dụng ${b.percentSpentInt}% ngân sách ${b.categoryName ?? ""} '
              'trong tháng này (${CurrencyFormat.formatVN(b.spentAmount)} / ${CurrencyFormat.formatVN(b.amount)}).',
          severity: InsightSeverity.warning,
          categoryName: b.categoryName,
          metricValue: '${b.percentSpentInt}%',
          suggestion: 'Chỉ còn lại ${CurrencyFormat.formatVN(b.remainingAmount)} cho danh mục này trong tháng.',
        ));
      }
    }

    return alerts;
  }

  /// Đánh giá sức khỏe tài chính & quy tắc 50/30/20
  static FinancialHealthResult calculateHealthScore({
    required int income,
    required int expense,
    required int totalSaved,
  }) {
    if (income <= 0) {
      return FinancialHealthResult(
        score: 50,
        status: 'Chưa đủ dữ liệu',
        description: 'Chưa có thông tin thu nhập tháng này để đánh giá.',
        expenseRatio: 0,
        savingsRatio: 0,
      );
    }

    final double expenseRatio = expense / income;
    final double savingsRatio = (income - expense) / income;

    int score = 100;

    // Trừ điểm nếu chi tiêu vượt hoặc sát thu nhập
    if (expenseRatio > 1.0) {
      score -= 60; // Bội chi nghiêm trọng
    } else if (expenseRatio > 0.8) {
      score -= 30; // Chi tiêu quá 80% thu nhập
    } else if (expenseRatio > 0.6) {
      score -= 10;
    }

    // Cộng điểm nếu có tỷ lệ tiết kiệm tốt
    if (savingsRatio >= 0.2) {
      score += 5; // Tiết kiệm từ 20% trở lên chuẩn 50/30/20
    }

    score = score.clamp(10, 100);

    String status;
    String description;

    if (score >= 85) {
      status = 'Rất tốt';
      description = 'Tài chính của bạn đang ở trạng thái rất lành mạnh, tiết kiệm tốt và chi tiêu kỷ luật.';
    } else if (score >= 70) {
      status = 'Tốt';
      description = 'Thu chi ở mức cân đối. Duy trì thói quen ghi chép và đầu tư thêm vào quỹ tiết kiệm.';
    } else if (score >= 50) {
      status = 'Cần cải thiện';
      description = 'Chi tiêu đang chiếm tỷ lệ lớn trong thu nhập. Nên kiểm soát lại các khoản chi không cần thiết.';
    } else {
      status = 'Báo động';
      description = 'Chi tiêu đã vượt hoặc xấp xỉ tổng thu nhập! Cần ngay lập tức cắt giảm chi phí linh hoạt.';
    }

    return FinancialHealthResult(
      score: score,
      status: status,
      description: description,
      expenseRatio: expenseRatio,
      savingsRatio: savingsRatio,
    );
  }

  /// Đưa ra gợi ý tiết kiệm thông minh dựa trên phân tích cơ cấu chi tiêu
  static List<AIInsightModel> generateSavingSuggestions({
    required List<Map<String, dynamic>> categorySpendings,
    required int totalIncome,
    required int totalExpense,
  }) {
    final List<AIInsightModel> suggestions = [];

    // Các danh mục dễ cắt giảm (Sở thích, linh hoạt)
    final flexibleCategories = ['Mua sắm', 'Giải trí', 'Ăn uống', 'Chi tiêu khác'];

    for (final item in categorySpendings) {
      final name = item['category_name'] as String? ?? '';
      final amount = item['total_amount'] as int? ?? 0;

      if (flexibleCategories.contains(name) && totalIncome > 0) {
        final double ratio = amount / totalIncome;
        if (ratio >= 0.15) {
          final int cutAmount = (amount * 0.1).round();
          suggestions.add(AIInsightModel(
            type: InsightType.savingSuggestion,
            title: 'Gợi ý tiết kiệm mục "$name"',
            message: 'Bạn đang dành ${(ratio * 100).round()}% thu nhập cho $name (${CurrencyFormat.formatVN(amount)}). '
                'Nếu cắt giảm 10% chi phí này, bạn sẽ tiết kiệm thêm được ${CurrencyFormat.formatVN(cutAmount)} mỗi tháng.',
            severity: InsightSeverity.info,
            categoryName: name,
            metricValue: '-10%',
            suggestion: 'Hãy thử chuyển khoản tiết kiệm này vào quỹ dự phòng hoặc mục tiêu tiết kiệm.',
          ));
        }
      }
    }

    // Đề xuất quy tắc 50/30/20 tổng quan
    if (totalIncome > 0) {
      final int idealNeeds = (totalIncome * 0.5).round();
      final int idealWants = (totalIncome * 0.3).round();
      final int idealSavings = (totalIncome * 0.2).round();

      suggestions.add(AIInsightModel(
        type: InsightType.spendingHabit,
        title: 'Lời khuyên theo Quy tắc 50/30/20',
        message: 'Với thu nhập ${CurrencyFormat.formatVN(totalIncome)}, cơ cấu lý tưởng đề xuất là:\n'
            '• Thiết yếu (50%): ${CurrencyFormat.formatVN(idealNeeds)}\n'
            '• Sở thích (30%): ${CurrencyFormat.formatVN(idealWants)}\n'
            '• Tiết kiệm (20%): ${CurrencyFormat.formatVN(idealSavings)}',
        severity: InsightSeverity.info,
        suggestion: 'Áp dụng phân bổ này để xây dựng ngân sách các tháng tiếp theo hiệu quả hơn.',
      ));
    }

    return suggestions;
  }

  /// Tổng hợp toàn bộ Insights phân tích cho người dùng
  static List<AIInsightModel> runFullAnalysis({
    required int currentExpense,
    required int monthlyIncome,
    required int totalBudget,
    required int currentDay,
    required int daysInMonth,
    required List<BudgetModel> budgets,
    required Map<String, int> currentMonthCategories,
    required Map<String, int> previousMonthCategories,
    required List<Map<String, dynamic>> categorySpendings,
  }) {
    final List<AIInsightModel> results = [];

    // 1. Cảnh báo ngân sách (Ưu tiên cao nhất)
    results.addAll(checkBudgetAlerts(budgets));

    // 2. Dự báo chi tiêu cuối tháng
    final forecast = forecastExpense(
      currentExpense: currentExpense,
      monthlyIncome: monthlyIncome,
      totalBudget: totalBudget,
      currentDay: currentDay,
      daysInMonth: daysInMonth,
    );
    if (forecast != null) results.add(forecast);

    // 3. Phát hiện chi tiêu tăng bất thường
    results.addAll(detectAnomalies(
      currentMonthSpending: currentMonthCategories,
      previousMonthSpending: previousMonthCategories,
    ));

    // 4. Gợi ý tiết kiệm và cơ cấu 50/30/20
    results.addAll(generateSavingSuggestions(
      categorySpendings: categorySpendings,
      totalIncome: monthlyIncome,
      totalExpense: currentExpense,
    ));

    return results;
  }
}
