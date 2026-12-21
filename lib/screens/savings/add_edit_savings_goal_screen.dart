import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/currency_format.dart';
import '../../core/utils/date_formatters.dart';
import '../../models/savings_goal_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/savings_provider.dart';
import '../../widgets/amount_text_field.dart';

class AddEditSavingsGoalScreen extends StatefulWidget {
  final SavingsGoalModel? goal;

  const AddEditSavingsGoalScreen({super.key, this.goal});

  @override
  State<AddEditSavingsGoalScreen> createState() => _AddEditSavingsGoalScreenState();
}

class _AddEditSavingsGoalScreenState extends State<AddEditSavingsGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _targetAmountController = TextEditingController();

  DateTime _startDate = DateTime.now();
  DateTime _deadline = DateTime.now().add(const Duration(days: 90));
  bool _isLoading = false;

  bool get _isEditing => widget.goal != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final g = widget.goal!;
      _nameController.text = g.name;
      _targetAmountController.text = CurrencyFormat.formatNumberOnly(g.targetAmount);
      _startDate = DateTime.tryParse(g.startDate) ?? DateTime.now();
      _deadline = DateTime.tryParse(g.deadline) ?? DateTime.now().add(const Duration(days: 90));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetAmountController.dispose();
    super.dispose();
  }

  Future<void> _selectDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _deadline = picked;
      });
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userId = auth.currentUserId;
    if (userId == null) return;

    final target = CurrencyFormat.parse(_targetAmountController.text);
    if (target <= 0) return;

    setState(() => _isLoading = true);

    final savingsProvider = Provider.of<SavingsProvider>(context, listen: false);
    bool success;

    if (_isEditing) {
      final updated = widget.goal!.copyWith(
        name: _nameController.text.trim(),
        targetAmount: target,
        deadline: DateFormatters.toIsoDateOnly(_deadline),
      );
      success = await savingsProvider.updateGoal(updated);
    } else {
      final newGoal = SavingsGoalModel(
        userId: userId,
        name: _nameController.text.trim(),
        targetAmount: target,
        savedAmount: 0,
        startDate: DateFormatters.toIsoDateOnly(_startDate),
        deadline: DateFormatters.toIsoDateOnly(_deadline),
        status: AppConstants.goalInProgress,
      );
      success = await savingsProvider.addGoal(newGoal);
    }

    setState(() => _isLoading = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Cập nhật mục tiêu thành công!' : 'Đã tạo mục tiêu tiết kiệm mới!'),
          backgroundColor: AppColors.income,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(savingsProvider.errorMessage ?? 'Không thể lưu mục tiêu.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Sửa mục tiêu tiết kiệm' : 'Tạo mục tiêu tiết kiệm'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Tên mục tiêu',
                  hintText: 'Ví dụ: Mua xe máy, Quỹ du lịch hè...',
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Vui lòng nhập tên mục tiêu.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              AmountTextField(
                controller: _targetAmountController,
                label: 'Số tiền cần đạt',
              ),
              const SizedBox(height: 20),

              // Chọn hạn chót (Deadline)
              InkWell(
                onTap: _selectDeadline,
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
                          const Icon(Icons.event_available_rounded, color: AppColors.primary, size: 20),
                          const SizedBox(width: 12),
                          const Text('Hạn chót dự kiến:', style: TextStyle(fontSize: 15)),
                        ],
                      ),
                      Text(
                        DateFormatters.formatDate(_deadline),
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
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _isLoading ? null : _handleSave,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                      )
                    : Text(_isEditing ? 'Lưu thay đổi' : 'Tạo mục tiêu ngay'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

