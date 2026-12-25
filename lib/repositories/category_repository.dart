import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/category_model.dart';

class CategoryRepository {
  SupabaseClient get _client => Supabase.instance.client;

  /// Lấy danh sách danh mục (Gồm danh mục mặc định hệ thống + danh mục riêng của user)
  Future<List<CategoryModel>> getCategories(String userId, {String? type}) async {
    var query = _client
        .from('categories')
        .select()
        .or('user_id.is.null,user_id.eq.$userId');

    if (type != null) {
      query = query.eq('type', type);
    }

    final List<dynamic> rows = await query.order('name', ascending: true);
    final categories = rows
        .map((m) => CategoryModel.fromMap(Map<String, dynamic>.from(m)))
        .toList();

    // Đưa danh mục mặc định (userId == null) lên trước
    categories.sort((a, b) {
      if (a.isDefault != b.isDefault) {
        return a.isDefault ? -1 : 1;
      }
      return a.name.compareTo(b.name);
    });

    return categories;
  }

  /// Lấy chi tiết 1 danh mục theo ID
  Future<CategoryModel?> getCategoryById(int id) async {
    final data = await _client
        .from('categories')
        .select()
        .eq('id', id)
        .maybeSingle();

    if (data == null) return null;
    return CategoryModel.fromMap(data);
  }

  /// Thêm danh mục mới cho người dùng
  Future<CategoryModel> addCategory(CategoryModel category) async {
    if (category.userId == null) {
      throw Exception('Không thể thêm danh mục hệ thống.');
    }
    if (category.name.trim().isEmpty) {
      throw Exception('Tên danh mục không được để trống.');
    }

    final inserted = await _client
        .from('categories')
        .insert({
          'user_id': category.userId,
          'name': category.name.trim(),
          'type': category.type,
          'icon': category.icon,
          'color': category.color,
        })
        .select()
        .single();

    return CategoryModel.fromMap(inserted);
  }

  /// Sửa danh mục người dùng (chỉ được sửa danh mục riêng của user)
  Future<void> updateCategory(CategoryModel category) async {
    if (category.id == null || category.userId == null) {
      throw Exception('Không thể chỉnh sửa danh mục hệ thống mặc định.');
    }

    await _client
        .from('categories')
        .update({
          'name': category.name.trim(),
          'type': category.type,
          'icon': category.icon,
          'color': category.color,
        })
        .eq('id', category.id!)
        .eq('user_id', category.userId!);
  }

  /// Xóa danh mục người dùng (Kiểm tra nếu đang có giao dịch thì không cho xóa)
  Future<void> deleteCategory(int categoryId, String userId) async {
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

    // Kiểm tra có giao dịch nào đang sử dụng danh mục này không
    final List<dynamic> txRows = await _client
        .from('transactions')
        .select('id')
        .eq('category_id', categoryId)
        .eq('user_id', userId);

    if (txRows.isNotEmpty) {
      throw Exception(
        'Không thể xóa vì có ${txRows.length} giao dịch đang sử dụng danh mục này.',
      );
    }

    await _client
        .from('categories')
        .delete()
        .eq('id', categoryId)
        .eq('user_id', userId);
  }
}
