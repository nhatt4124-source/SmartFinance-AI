import 'package:flutter/material.dart';
import '../core/constants/default_categories.dart';

class CategoryModel {
  final int? id;
  final String? userId; // null đối với danh mục hệ thống mặc định
  final String name;
  final String type; // 'income' | 'expense'
  final String icon;
  final String color;

  CategoryModel({
    this.id,
    this.userId,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
  });

  bool get isDefault => userId == null;

  IconData get iconData => DefaultCategories.getIconData(icon);
  Color get colorData => DefaultCategories.parseColor(color);

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'user_id': userId,
      'name': name,
      'type': type,
      'icon': icon,
      'color': color,
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: (map['id'] as num?)?.toInt(),
      userId: map['user_id']?.toString(),
      name: map['name'] as String? ?? '',
      type: map['type'] as String? ?? 'expense',
      icon: map['icon'] as String? ?? 'category',
      color: map['color'] as String? ?? '#0984E3',
    );
  }

  CategoryModel copyWith({
    int? id,
    String? userId,
    String? name,
    String? type,
    String? icon,
    String? color,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      color: color ?? this.color,
    );
  }
}
