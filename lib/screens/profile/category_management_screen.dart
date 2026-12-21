import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/category_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';
import '../../widgets/category_icon_picker.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/custom_card.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() => _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddCategoryDialog(String defaultType) {
    final nameController = TextEditingController();
    String selectedIcon = 'category';
    String selectedColor = '#6C5CE7';
    String type = defaultType;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              top: 20,
              left: 20,
              right: 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Thêm danh mục mới',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),

                  // Chọn loại
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: AppConstants.typeExpense, label: Text('Chi tiêu')),
                      ButtonSegment(value: AppConstants.typeIncome, label: Text('Thu nhập')),
                    ],
                    selected: {type},
                    onSelectionChanged: (val) {
                      setModalState(() {
                        type = val.first;
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Tên danh mục',
                      hintText: 'Ví dụ: Cà phê, Xăng xe, Tiền tip...',
                    ),
                  ),
                  const SizedBox(height: 16),

                  CategoryIconPicker(
                    selectedIcon: selectedIcon,
                    selectedColor: selectedColor,
                    onIconSelected: (icon) => setModalState(() => selectedIcon = icon),
                    onColorSelected: (color) => setModalState(() => selectedColor = color),
                  ),
                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;

                      final auth = Provider.of<AuthProvider>(context, listen: false);
                      final catProvider = Provider.of<CategoryProvider>(context, listen: false);

                      final newCat = CategoryModel(
                        userId: auth.currentUserId,
                        name: name,
                        type: type,
                        icon: selectedIcon,
                        color: selectedColor,
                      );

                      final success = await catProvider.addCategory(newCat);
                      if (context.mounted && success) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Đã thêm danh mục thành công!'),
                            backgroundColor: AppColors.income,
                          ),
                        );
                      }
                    },
                    child: const Text('Thêm danh mục'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleDeleteCategory(CategoryModel cat) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Xóa danh mục',
      content: 'Bạn có chắc muốn xóa danh mục "${cat.name}"? Danh mục chỉ có thể xóa khi không có giao dịch nào đang sử dụng.',
      confirmText: 'Xóa danh mục',
      isDestructive: true,
    );

    if (!confirmed || !mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final catProvider = Provider.of<CategoryProvider>(context, listen: false);

    final success = await catProvider.deleteCategory(cat.id!, auth.currentUserId!);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa danh mục thành công.'),
          backgroundColor: AppColors.income,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(catProvider.errorMessage ?? 'Xóa danh mục thất bại.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catProvider = Provider.of<CategoryProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý danh mục'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: 'Chi tiêu (${catProvider.expenseCategories.length})'),
            Tab(text: 'Thu nhập (${catProvider.incomeCategories.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showAddCategoryDialog(
            _tabController.index == 0 ? AppConstants.typeExpense : AppConstants.typeIncome,
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCategoryList(catProvider.expenseCategories),
          _buildCategoryList(catProvider.incomeCategories),
        ],
      ),
    );
  }

  Widget _buildCategoryList(List<CategoryModel> categories) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: categories.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, index) {
        final cat = categories[index];

        return CustomCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cat.colorData.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(cat.iconData, color: cat.colorData, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cat.name,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      cat.isDefault ? 'Danh mục hệ thống mặc định' : 'Danh mục tự tạo',
                      style: TextStyle(
                        fontSize: 12,
                        color: cat.isDefault ? Colors.grey : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              if (!cat.isDefault)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                  onPressed: () => _handleDeleteCategory(cat),
                ),
            ],
          ),
        );
      },
    );
  }
}

