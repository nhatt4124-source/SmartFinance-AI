import 'package:flutter/material.dart';

class CategoryItemDef {
  final String name;
  final String type; // 'income' | 'expense'
  final String icon; // Icon name string
  final String color; // Hex color string

  const CategoryItemDef({
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
  });
}

class DefaultCategories {
  // 5 Danh mục thu nhập mặc định
  static const List<CategoryItemDef> incomeCategories = [
    CategoryItemDef(
      name: 'Lương',
      type: 'income',
      icon: 'account_balance_wallet',
      color: '#00B894',
    ),
    CategoryItemDef(
      name: 'Thưởng',
      type: 'income',
      icon: 'card_giftcard',
      color: '#0984E3',
    ),
    CategoryItemDef(
      name: 'Kinh doanh',
      type: 'income',
      icon: 'store',
      color: '#6C5CE7',
    ),
    CategoryItemDef(
      name: 'Tiền được cho',
      type: 'income',
      icon: 'volunteer_activism',
      color: '#E84393',
    ),
    CategoryItemDef(
      name: 'Thu nhập khác',
      type: 'income',
      icon: 'savings',
      color: '#00CEC9',
    ),
  ];

  // 9 Danh mục chi tiêu mặc định
  static const List<CategoryItemDef> expenseCategories = [
    CategoryItemDef(
      name: 'Ăn uống',
      type: 'expense',
      icon: 'restaurant',
      color: '#FF7675',
    ),
    CategoryItemDef(
      name: 'Mua sắm',
      type: 'expense',
      icon: 'shopping_bag',
      color: '#FD79A8',
    ),
    CategoryItemDef(
      name: 'Di chuyển',
      type: 'expense',
      icon: 'directions_car',
      color: '#74B9FF',
    ),
    CategoryItemDef(
      name: 'Nhà ở',
      type: 'expense',
      icon: 'home',
      color: '#E17055',
    ),
    CategoryItemDef(
      name: 'Học tập',
      type: 'expense',
      icon: 'school',
      color: '#6C5CE7',
    ),
    CategoryItemDef(
      name: 'Giải trí',
      type: 'expense',
      icon: 'sports_esports',
      color: '#A29BFE',
    ),
    CategoryItemDef(
      name: 'Y tế',
      type: 'expense',
      icon: 'medical_services',
      color: '#00B894',
    ),
    CategoryItemDef(
      name: 'Hóa đơn',
      type: 'expense',
      icon: 'receipt_long',
      color: '#FDCB6E',
    ),
    CategoryItemDef(
      name: 'Chi tiêu khác',
      type: 'expense',
      icon: 'more_horiz',
      color: '#B2BEC3',
    ),
  ];

  static List<CategoryItemDef> get all => [
        ...incomeCategories,
        ...expenseCategories,
      ];

  // Helper map icon string to IconData
  static IconData getIconData(String iconName) {
    switch (iconName) {
      // Income
      case 'account_balance_wallet':
        return Icons.account_balance_wallet;
      case 'card_giftcard':
        return Icons.card_giftcard;
      case 'store':
        return Icons.store;
      case 'volunteer_activism':
        return Icons.volunteer_activism;
      case 'savings':
        return Icons.savings;
      // Expense
      case 'restaurant':
        return Icons.restaurant;
      case 'shopping_bag':
        return Icons.shopping_bag;
      case 'directions_car':
        return Icons.directions_car;
      case 'home':
        return Icons.home;
      case 'school':
        return Icons.school;
      case 'sports_esports':
        return Icons.sports_esports;
      case 'medical_services':
        return Icons.medical_services;
      case 'receipt_long':
        return Icons.receipt_long;
      case 'more_horiz':
        return Icons.more_horiz;
      // Additional general icons
      case 'flight':
        return Icons.flight;
      case 'fitness_center':
        return Icons.fitness_center;
      case 'local_gas_station':
        return Icons.local_gas_station;
      case 'pets':
        return Icons.pets;
      case 'phone_android':
        return Icons.phone_android;
      case 'movie':
        return Icons.movie;
      case 'coffee':
        return Icons.coffee;
      default:
        return Icons.category;
    }
  }

  // Helper parse Hex color string to Color
  static Color parseColor(String hexColor) {
    try {
      String hex = hexColor.replaceAll('#', '');
      if (hex.length == 6) {
        hex = 'FF$hex';
      }
      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return Colors.blue;
    }
  }
}

