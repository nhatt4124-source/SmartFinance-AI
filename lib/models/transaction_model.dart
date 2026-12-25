import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/default_categories.dart';

class TransactionModel {
  final int? id;
  final String userId;
  final int categoryId;
  final String type; // 'income' | 'expense'
  final int amount; // Lưu số tiền VNĐ kiểu INTEGER/BIGINT tránh sai số
  final String? note;
  final String transactionDate; // ISO 8601
  final String createdAt;

  // Thuộc tính join thêm từ Category để hiển thị tiện lợi
  final String? categoryName;
  final String? categoryIcon;
  final String? categoryColor;

  TransactionModel({
    this.id,
    required this.userId,
    required this.categoryId,
    required this.type,
    required this.amount,
    this.note,
    required this.transactionDate,
    required this.createdAt,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
  });

  bool get isIncome => type == AppConstants.typeIncome;
  bool get isExpense => type == AppConstants.typeExpense;

  IconData get iconData => DefaultCategories.getIconData(categoryIcon ?? 'category');
  Color get colorData => DefaultCategories.parseColor(categoryColor ?? '#6C5CE7');

  DateTime get dateTime {
    try {
      return DateTime.parse(transactionDate).toLocal();
    } catch (_) {
      return DateTime.now();
    }
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'user_id': userId,
      'category_id': categoryId,
      'type': type,
      'amount': amount,
      'note': note,
      'transaction_date': transactionDate,
      'created_at': createdAt,
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    final catMap = map['categories'] is Map<String, dynamic>
        ? map['categories'] as Map<String, dynamic>
        : null;

    return TransactionModel(
      id: (map['id'] as num?)?.toInt(),
      userId: map['user_id']?.toString() ?? '',
      categoryId: (map['category_id'] as num?)?.toInt() ?? 0,
      type: map['type'] as String? ?? AppConstants.typeExpense,
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      note: map['note'] as String?,
      transactionDate: map['transaction_date']?.toString() ?? '',
      createdAt: map['created_at']?.toString() ?? '',
      categoryName: (map['category_name'] as String?) ?? (catMap?['name'] as String?),
      categoryIcon: (map['category_icon'] as String?) ?? (catMap?['icon'] as String?),
      categoryColor: (map['category_color'] as String?) ?? (catMap?['color'] as String?),
    );
  }

  TransactionModel copyWith({
    int? id,
    String? userId,
    int? categoryId,
    String? type,
    int? amount,
    String? note,
    String? transactionDate,
    String? createdAt,
    String? categoryName,
    String? categoryIcon,
    String? categoryColor,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
      categoryName: categoryName ?? this.categoryName,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      categoryColor: categoryColor ?? this.categoryColor,
    );
  }
}
