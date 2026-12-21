import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_format.dart';
import '../../models/budget_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/category_provider.dart';
import '../../widgets/amount_text_field.dart';

class AddEditBudgetDialog extends StatefulWidget {
  final BudgetModel? budget;
  final int month;
  final int year;

  const AddEditBudgetDialog({
    super.key,
    this.budget,
    required this.month,
    required this.year,
  });

  static Future<void> show(
    BuildContext context, {
    BudgetModel? budget,
    required int month,
    required int year,
  }) async {
    await showDialog(
      context: context,
      builder: (ctx) => AddEditBudgetDialog(
        budget: budget,
        month: month,
        year: year,
      ),
    );
  }

  @override
  State<AddEditBudgetDialog> createState() => _AddEditBudgetDialogState();
}

class _AddEditBudgetDialogState extends State<AddEditBudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  int? _selectedCategoryId;
  bool _isLoading = false;

  bool get _isEditing => widget.budget != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _selectedCategoryId = widget.budget!.categoryId;
      _amountController.text = CurrencyFormat.formatNumberOnly(widget.budget!.amount);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentUserId != null) {
        final catProvider = Provider.of<CategoryProvider>(context, listen: false);
        catProvider.loadCategories(auth.currentUserId!).then((_) {
          if (mounted && _selectedCategoryId == null && catProvider.expenseCategories.isNotEmpty) {
            setState(() {
              _selectedCategoryId = catProvider.expenseCategories.first.id;
            });
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userId = auth.currentUserId;
    if (userId == null) return;

    final amount = CurrencyFormat.parse(_amountController.text);
    if (amount <= 0) return;

    setState(() => _isLoading = true);

    final budgetProvider = Provider.of<BudgetProvider>(context, listen: false);
    final newBudget = BudgetModel(
      id: widget.budget?.id,
      userId: userId,
      categoryId: _selectedCategoryId!,
      amount: amount,
      month: widget.month,
      year: widget.year,
    );

    final success = await budgetProvider.saveBudget(newBudget);
    setState(() => _isLoading = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Cập nhật ngân sách thành công!' : 'Đã thiết lập ngân sách mới!'),
          backgroundColor: AppColors.income,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(budgetProvider.errorMessage ?? 'Không thể lưu ngân sách.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catProvider = Provider.of<CategoryProvider>(context);
    final expenseCategories = catProvider.expenseCategories;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        _isEditing ? 'Sửa hạn mức ngân sách' : 'Thiết lập ngân sách',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tháng ${widget.month}/${widget.year}',
                style: const TextStyle(fontSize: 14, color: AppColors.primary, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),

              // Chọn danh mục
              const Text('Danh mục chi tiêu', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                value: _selectedCategoryId,
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                items: expenseCategories.map((c) {
                  return DropdownMenuItem<int>(
                    value: c.id,
                    child: Row(
                      children: [
                        Icon(c.iconData, color: c.colorData, size: 20),
                        const SizedBox(width: 8),
                        Text(c.name),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: _isEditing
                    ? null // Khi sửa thì không đổi category
                    : (val) {
                        setState(() {
                          _selectedCategoryId = val;
                        });
                      },
              ),
              const SizedBox(height: 18),

              // Nhập hạn mức tiền
              AmountTextField(
                controller: _amountController,
                label: 'Hạn mức ngân sách',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleSave,
          child: _isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                )
              : const Text('Lưu'),
        ),
      ],
    );
  }
}
