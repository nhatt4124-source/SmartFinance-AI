import 'package:flutter/material.dart';

enum InsightType {
  budgetWarning,    // Cảnh báo ngân sách chạm 80% hoặc vượt 100%
  expenseForecast,  // Dự báo tổng chi tiêu cuối tháng
  spendingHabit,    // Thói quen chi tiêu & tỷ lệ cơ cấu
  savingSuggestion, // Đề xuất tiết kiệm & quy tắc 50/30/20
  financialHealth,  // Điểm số sức khỏe tài chính
  anomalyAlert,     // Cảnh báo tăng đột biến so với tháng trước
}

enum InsightSeverity {
  info,
  success,
  warning,
  danger,
}

class AIInsightModel {
  final InsightType type;
  final String title;
  final String message;
  final InsightSeverity severity;
  final String? metricValue;
  final String? categoryName;
  final String? suggestion;
  final DateTime timestamp;

  AIInsightModel({
    required this.type,
    required this.title,
    required this.message,
    required this.severity,
    this.metricValue,
    this.categoryName,
    this.suggestion,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Color get color {
    switch (severity) {
      case InsightSeverity.success:
        return const Color(0xFF00B894);
      case InsightSeverity.warning:
        return const Color(0xFFF39C12);
      case InsightSeverity.danger:
        return const Color(0xFFD63031);
      case InsightSeverity.info:
        return const Color(0xFF6C5CE7);
    }
  }

  IconData get iconData {
    switch (type) {
      case InsightType.budgetWarning:
        return Icons.warning_amber_rounded;
      case InsightType.expenseForecast:
        return Icons.auto_graph_rounded;
      case InsightType.spendingHabit:
        return Icons.pie_chart_outline_rounded;
      case InsightType.savingSuggestion:
        return Icons.tips_and_updates_rounded;
      case InsightType.financialHealth:
        return Icons.health_and_safety_rounded;
      case InsightType.anomalyAlert:
        return Icons.trending_up_rounded;
    }
  }
}
