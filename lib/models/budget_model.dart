import 'package:flutter/material.dart';
import '../core/constants/default_categories.dart';

class BudgetModel {
  final int? id;
  final int userId;
  final int categoryId;
  final int amount; // Hạn mức ngân sách (INTEGER VNĐ)
  final int month;
  final int year;

  // Thuộc tính join & tính toán thực tế từ SQLite
  final int spentAmount;
  final String? categoryName;
  final String? categoryIcon;
  final String? categoryColor;

  BudgetModel({
    this.id,
    required this.userId,
    required this.categoryId,
    required this.amount,
    required this.month,
    required this.year,
    this.spentAmount = 0,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
  });

  int get remainingAmount => amount - spentAmount;
  double get percentSpent => amount > 0 ? (spentAmount / amount) : 0.0;
  int get percentSpentInt => (percentSpent * 100).round();

  bool get isWarning => percentSpent >= 0.8 && percentSpent < 1.0;
  bool get isExceeded => percentSpent >= 1.0;

  IconData get iconData => DefaultCategories.getIconData(categoryIcon ?? 'category');
  Color get colorData => DefaultCategories.parseColor(categoryColor ?? '#6C5CE7');

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'user_id': userId,
      'category_id': categoryId,
      'amount': amount,
      'month': month,
      'year': year,
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      categoryId: map['category_id'] as int,
      amount: map['amount'] as int? ?? 0,
      month: map['month'] as int? ?? DateTime.now().month,
      year: map['year'] as int? ?? DateTime.now().year,
      spentAmount: map['spent_amount'] as int? ?? 0,
      categoryName: map['category_name'] as String?,
      categoryIcon: map['category_icon'] as String?,
      categoryColor: map['category_color'] as String?,
    );
  }

  BudgetModel copyWith({
    int? id,
    int? userId,
    int? categoryId,
    int? amount,
    int? month,
    int? year,
    int? spentAmount,
    String? categoryName,
    String? categoryIcon,
    String? categoryColor,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      month: month ?? this.month,
      year: year ?? this.year,
      spentAmount: spentAmount ?? this.spentAmount,
      categoryName: categoryName ?? this.categoryName,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      categoryColor: categoryColor ?? this.categoryColor,
    );
  }
}

