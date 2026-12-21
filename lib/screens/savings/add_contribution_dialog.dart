import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_format.dart';
import '../../core/utils/date_formatters.dart';
import '../../models/savings_goal_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/savings_provider.dart';
import '../../widgets/amount_text_field.dart';

class AddContributionDialog extends StatefulWidget {
  final SavingsGoalModel goal;

  const AddContributionDialog({super.key, required this.goal});

  static Future<void> show(BuildContext context, {required SavingsGoalModel goal}) async {
    await showDialog(
      context: context,
      builder: (ctx) => AddContributionDialog(goal: goal),
    );
  }

  @override
  State<AddContributionDialog> createState() => _AddContributionDialogState();
}

class _AddContributionDialogState extends State<AddContributionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userId = auth.currentUserId;
    if (userId == null) return;

    final amount = CurrencyFormat.parse(_amountController.text);
    if (amount <= 0) return;

    setState(() => _isLoading = true);

    final savingsProvider = Provider.of<SavingsProvider>(context, listen: false);
    final success = await savingsProvider.addContribution(
      goalId: widget.goal.id!,
      userId: userId,
      amount: amount,
      date: DateFormatters.toIsoString(_selectedDate),
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
    );

    setState(() => _isLoading = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã nạp ${CurrencyFormat.formatVN(amount)} vào "${widget.goal.name}"!'),
          backgroundColor: AppColors.income,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(savingsProvider.errorMessage ?? 'Không thể ghi nhận đóng góp.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.savings_rounded, color: AppColors.income),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Góp tiền tiết kiệm',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Mục tiêu: ${widget.goal.name}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Còn thiếu: ${CurrencyFormat.formatVN(widget.goal.remainingAmount)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),

              AmountTextField(
                controller: _amountController,
                label: 'Số tiền đóng góp',
                autoFocus: true,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú (Tùy chọn)',
                  hintText: 'Ví dụ: Trích từ tiền thưởng, tiết kiệm tuần...',
                  prefixIcon: Icon(Icons.note_alt_outlined),
                ),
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
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.income,
            foregroundColor: Colors.white,
          ),
          onPressed: _isLoading ? null : _handleSave,
          child: _isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                )
              : const Text('Xác nhận góp tiền'),
        ),
      ],
    );
  }
}
