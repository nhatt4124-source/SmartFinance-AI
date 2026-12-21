import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/currency_format.dart';
import '../../core/utils/date_formatters.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/amount_text_field.dart';

class AddEditTransactionScreen extends StatefulWidget {
  final TransactionModel? transaction;
  final String? initialType;

  const AddEditTransactionScreen({
    super.key,
    this.transaction,
    this.initialType,
  });

  @override
  State<AddEditTransactionScreen> createState() => _AddEditTransactionScreenState();
}

class _AddEditTransactionScreenState extends State<AddEditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late String _selectedType;
  int? _selectedCategoryId;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  bool get _isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final tx = widget.transaction!;
      _selectedType = tx.type;
      _selectedCategoryId = tx.categoryId;
      _selectedDate = tx.dateTime;
      _amountController.text = CurrencyFormat.formatNumberOnly(tx.amount);
      _noteController.text = tx.note ?? '';
    } else {
      _selectedType = widget.initialType ?? AppConstants.typeExpense;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentUserId != null) {
        final catProvider = Provider.of<CategoryProvider>(context, listen: false);
        catProvider.loadCategories(auth.currentUserId!).then((_) {
          if (mounted && _selectedCategoryId == null) {
            final list = _selectedType == AppConstants.typeIncome
                ? catProvider.incomeCategories
                : catProvider.expenseCategories;
            if (list.isNotEmpty) {
              setState(() {
                _selectedCategoryId = list.first.id;
              });
            }
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn danh mục.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userId = auth.currentUserId;
    if (userId == null) return;

    final amount = CurrencyFormat.parse(_amountController.text);
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Số tiền giao dịch phải lớn hơn 0.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final txProvider = Provider.of<TransactionProvider>(context, listen: false);
    final budgetProvider = Provider.of<BudgetProvider>(context, listen: false);

    bool success;
    if (_isEditing) {
      final updated = widget.transaction!.copyWith(
        type: _selectedType,
        categoryId: _selectedCategoryId!,
        amount: amount,
        note: _noteController.text.trim(),
        transactionDate: DateFormatters.toIsoString(_selectedDate),
      );
      success = await txProvider.updateTransaction(updated);
    } else {
      final newTx = TransactionModel(
        userId: userId,
        categoryId: _selectedCategoryId!,
        type: _selectedType,
        amount: amount,
        note: _noteController.text.trim(),
        transactionDate: DateFormatters.toIsoString(_selectedDate),
        createdAt: DateFormatters.toIsoString(DateTime.now()),
      );
      success = await txProvider.addTransaction(newTx);
    }

    // Làm mới ngân sách để đồng bộ tiến độ
    await budgetProvider.loadBudgets(userId);

    setState(() => _isLoading = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Cập nhật giao dịch thành công!' : 'Đã thêm giao dịch mới!'),
          backgroundColor: AppColors.income,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(txProvider.errorMessage ?? 'Không thể lưu giao dịch.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catProvider = Provider.of<CategoryProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final categories = _selectedType == AppConstants.typeIncome
        ? catProvider.incomeCategories
        : catProvider.expenseCategories;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Chỉnh sửa giao dịch' : 'Thêm giao dịch'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Chuyển loại giao dịch (Chi tiêu / Thu nhập)
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: AppConstants.typeExpense,
                    icon: Icon(Icons.remove_circle_outline),
                    label: Text('Chi tiêu'),
                  ),
                  ButtonSegment(
                    value: AppConstants.typeIncome,
                    icon: Icon(Icons.add_circle_outline),
                    label: Text('Thu nhập'),
                  ),
                ],
                selected: {_selectedType},
                onSelectionChanged: (val) {
                  setState(() {
                    _selectedType = val.first;
                    // Reset category if not in list
                    final list = _selectedType == AppConstants.typeIncome
                        ? catProvider.incomeCategories
                        : catProvider.expenseCategories;
                    if (list.isNotEmpty) {
                      _selectedCategoryId = list.first.id;
                    }
                  });
                },
              ),
              const SizedBox(height: 24),

              // 2. Nhập số tiền VNĐ
              AmountTextField(
                controller: _amountController,
                autoFocus: !_isEditing,
              ),
              const SizedBox(height: 20),

              // 3. Chọn ngày giao dịch
              InkWell(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? const Color(0xFF3B405A) : const Color(0xFFE0E0E0),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 20),
                          const SizedBox(width: 12),
                          const Text('Ngày giao dịch:', style: TextStyle(fontSize: 15)),
                        ],
                      ),
                      Text(
                        DateFormatters.formatFriendlyDate(_selectedDate),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 4. Nhập ghi chú
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú (Tùy chọn)',
                  hintText: 'Nhập ghi chú hoặc mô tả',
                  prefixIcon: Icon(Icons.edit_note_rounded),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 24),

              // 5. Chọn Danh mục (Grid)
              const Text(
                'Danh mục',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              if (categories.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(child: Text('Đang tải danh mục...')),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: categories.length,
                  itemBuilder: (ctx, index) {
                    final cat = categories[index];
                    final isSelected = cat.id == _selectedCategoryId;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCategoryId = cat.id;
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? cat.colorData.withOpacity(0.18)
                              : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? cat.colorData : Colors.grey.withOpacity(0.2),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: cat.colorData.withOpacity(0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(cat.iconData, color: cat.colorData, size: 24),
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                cat.name,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected ? cat.colorData : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

              const SizedBox(height: 32),

              // 6. Nút Lưu
              ElevatedButton(
                onPressed: _isLoading ? null : _handleSave,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(_isEditing ? 'Lưu thay đổi' : 'Hoàn tất giao dịch'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
