import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../core/database/database_helper.dart';

class BackupService {
  final DatabaseHelper _dbHelper;

  BackupService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Xuất toàn bộ dữ liệu tài chính của người dùng thành chuỗi JSON bảo mật
  /// (Không bao gồm mật khẩu hay thông tin nhạy cảm của bảng users)
  Future<String> exportUserDataToJson(int userId) async {
    final db = await _dbHelper.database;

    // 1. Categories riêng của user
    final customCategories = await db.query(
      'categories',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    // 2. Transactions
    final transactions = await db.query(
      'transactions',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    // 3. Budgets
    final budgets = await db.query(
      'budgets',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    // 4. Savings Goals & Contributions
    final goals = await db.query(
      'savings_goals',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    final List<Map<String, dynamic>> contributions = [];
    for (final g in goals) {
      final contribs = await db.query(
        'savings_contributions',
        where: 'goal_id = ?',
        whereArgs: [g['id']],
      );
      contributions.addAll(contribs);
    }

    final backupPayload = {
      'app': 'SmartFinance AI',
      'version': '1.0.0',
      'export_date': DateTime.now().toIso8601String(),
      'categories': customCategories,
      'transactions': transactions,
      'budgets': budgets,
      'savings_goals': goals,
      'savings_contributions': contributions,
    };

    return jsonEncode(backupPayload);
  }

  /// Khôi phục dữ liệu người dùng từ chuỗi JSON
  Future<void> restoreUserDataFromJson(int userId, String jsonString) async {
    final Map<String, dynamic> data = jsonDecode(jsonString);
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      // 1. Phục hồi danh mục tùy chỉnh nếu có
      if (data.containsKey('categories') && data['categories'] is List) {
        final List categories = data['categories'];
        for (final item in categories) {
          final catMap = Map<String, dynamic>.from(item);
          catMap['user_id'] = userId;
          catMap.remove('id'); // Tạo id mới
          await txn.insert('categories', catMap, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // 2. Phục hồi transactions
      if (data.containsKey('transactions') && data['transactions'] is List) {
        final List txList = data['transactions'];
        for (final item in txList) {
          final txMap = Map<String, dynamic>.from(item);
          txMap['user_id'] = userId;
          txMap.remove('id');
          await txn.insert('transactions', txMap);
        }
      }

      // 3. Phục hồi budgets
      if (data.containsKey('budgets') && data['budgets'] is List) {
        final List budgetList = data['budgets'];
        for (final item in budgetList) {
          final bMap = Map<String, dynamic>.from(item);
          bMap['user_id'] = userId;
          bMap.remove('id');
          await txn.insert('budgets', bMap, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      // 4. Phục hồi savings_goals
      if (data.containsKey('savings_goals') && data['savings_goals'] is List) {
        final List goalList = data['savings_goals'];
        for (final item in goalList) {
          final gMap = Map<String, dynamic>.from(item);
          gMap['user_id'] = userId;
          gMap.remove('id');
          await txn.insert('savings_goals', gMap);
        }
      }
    });
  }
}

