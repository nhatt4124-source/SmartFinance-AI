import 'package:sqflite/sqflite.dart';
import '../core/database/database_helper.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final DatabaseHelper _dbHelper;

  CategoryRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Lấy danh sách danh mục (Gồm danh mục mặc định hệ thống + danh mục riêng của user)
  Future<List<CategoryModel>> getCategories(int userId, {String? type}) async {
    final db = await _dbHelper.database;

    String whereClause = '(user_id IS NULL OR user_id = ?)';
    List<dynamic> whereArgs = [userId];

    if (type != null) {
      whereClause += ' AND type = ?';
      whereArgs.add(type);
    }

    final maps = await db.query(
      'categories',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'user_id ASC, name ASC',
    );

    return maps.map((m) => CategoryModel.fromMap(m)).toList();
  }

  /// Lấy chi tiết 1 danh mục theo ID
  Future<CategoryModel?> getCategoryById(int id) async {
    final db = await _dbHelper.database;
    final results = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return CategoryModel.fromMap(results.first);
  }

  /// Thêm danh mục mới cho người dùng
  Future<CategoryModel> addCategory(CategoryModel category) async {
    if (category.userId == null) {
      throw Exception('Không thể thêm danh mục hệ thống.');
    }
    if (category.name.trim().isEmpty) {
      throw Exception('Tên danh mục không được để trống.');
    }

    final db = await _dbHelper.database;
    final id = await db.insert('categories', category.toMap());
    return category.copyWith(id: id);
  }

  /// Sửa danh mục người dùng (chỉ được sửa danh mục riêng của user)
  Future<void> updateCategory(CategoryModel category) async {
    if (category.id == null || category.userId == null) {
      throw Exception('Không thể chỉnh sửa danh mục hệ thống mặc định.');
    }

    final db = await _dbHelper.database;
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ? AND user_id = ?',
      whereArgs: [category.id, category.userId],
    );
  }

  /// Xóa danh mục người dùng (Kiểm tra nếu đang có giao dịch thì không cho xóa)
  Future<void> deleteCategory(int categoryId, int userId) async {
    final db = await _dbHelper.database;

    // 1. Kiểm tra có phải danh mục mặc định không
    final cat = await getCategoryById(categoryId);
    if (cat == null) {
      throw Exception('Danh mục không tồn tại.');
    }
    if (cat.userId == null) {
      throw Exception('Không thể xóa danh mục mặc định của hệ thống.');
    }
    if (cat.userId != userId) {
      throw Exception('Bạn không có quyền xóa danh mục này.');
    }

    // 2. Kiểm tra có giao dịch nào đang sử dụng danh mục này không
    final txCount = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM transactions WHERE category_id = ? AND user_id = ?',
      [categoryId, userId],
    ));

    if (txCount != null && txCount > 0) {
      throw Exception('Không thể xóa vì có $txCount giao dịch đang sử dụng danh mục này.');
    }

    // 3. Xóa danh mục
    await db.delete(
      'categories',
      where: 'id = ? AND user_id = ?',
      whereArgs: [categoryId, userId],
    );
  }
}
