import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../constants/default_categories.dart';
import 'database_factory_init.dart';

class DatabaseHelper {
  static const String _dbName = 'smartfinance_ai.db';
  static const int _dbVersion = 1;

  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    initDatabaseFactory();
    final path = kIsWeb ? _dbName : join(await getDatabasesPath(), _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        // Bắt buộc bật kiểm tra khóa ngoại trong SQLite
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Bảng users
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        created_at TEXT NOT NULL
      );
    ''');

    // 2. Bảng categories
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        icon TEXT NOT NULL,
        color TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      );
    ''');

    // 3. Bảng transactions
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        amount INTEGER NOT NULL CHECK(amount > 0),
        note TEXT,
        transaction_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT
      );
    ''');

    // 4. Bảng budgets
    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        amount INTEGER NOT NULL CHECK(amount > 0),
        month INTEGER NOT NULL CHECK(month BETWEEN 1 AND 12),
        year INTEGER NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE,
        UNIQUE (user_id, category_id, month, year)
      );
    ''');

    // 5. Bảng savings_goals
    await db.execute('''
      CREATE TABLE savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        target_amount INTEGER NOT NULL CHECK(target_amount > 0),
        saved_amount INTEGER NOT NULL DEFAULT 0 CHECK(saved_amount >= 0),
        start_date TEXT NOT NULL,
        deadline TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'in_progress' CHECK(status IN ('in_progress', 'completed')),
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      );
    ''');

    // 6. Bảng savings_contributions
    await db.execute('''
      CREATE TABLE savings_contributions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL,
        amount INTEGER NOT NULL CHECK(amount > 0),
        contribution_date TEXT NOT NULL,
        note TEXT,
        FOREIGN KEY (goal_id) REFERENCES savings_goals (id) ON DELETE CASCADE
      );
    ''');

    // Thiết lập Indexes cho tìm kiếm & thống kê tối ưu
    await db.execute('CREATE INDEX idx_transactions_user_date ON transactions(user_id, transaction_date);');
    await db.execute('CREATE INDEX idx_transactions_user_cat ON transactions(user_id, category_id);');
    await db.execute('CREATE INDEX idx_budgets_user_my ON budgets(user_id, year, month);');
    await db.execute('CREATE INDEX idx_savings_user ON savings_goals(user_id);');
    await db.execute('CREATE INDEX idx_contributions_goal ON savings_contributions(goal_id);');

    // Seed danh mục hệ thống mặc định (user_id = NULL)
    final batch = db.batch();
    for (final cat in DefaultCategories.all) {
      batch.insert('categories', {
        'user_id': null,
        'name': cat.name,
        'type': cat.type,
        'icon': cat.icon,
        'color': cat.color,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Sẵn sàng hỗ trợ migration khi nâng cấp schema phiên bản sau
  }

  /// Đóng kết nối database
  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }

  /// Xóa toàn bộ dữ liệu tài chính của một người dùng cụ thể
  Future<void> clearUserData(int userId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions', where: 'user_id = ?', whereArgs: [userId]);
      await txn.delete('budgets', where: 'user_id = ?', whereArgs: [userId]);
      
      // Xóa savings_contributions của user thông qua goals
      final goals = await txn.query('savings_goals', columns: ['id'], where: 'user_id = ?', whereArgs: [userId]);
      for (final g in goals) {
        await txn.delete('savings_contributions', where: 'goal_id = ?', whereArgs: [g['id']]);
      }
      await txn.delete('savings_goals', where: 'user_id = ?', whereArgs: [userId]);
      await txn.delete('categories', where: 'user_id = ?', whereArgs: [userId]);
    });
  }
}

