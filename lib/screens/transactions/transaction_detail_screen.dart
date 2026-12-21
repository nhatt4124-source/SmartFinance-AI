import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_format.dart';
import '../../core/utils/date_formatters.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/custom_card.dart';
import 'add_edit_transaction_screen.dart';

class TransactionDetailScreen extends StatelessWidget {
  final TransactionModel transaction;

  const TransactionDetailScreen({super.key, required this.transaction});

  Future<void> _handleDelete(BuildContext context) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Xóa giao dịch',
      content: 'Bạn có chắc chắn muốn xóa giao dịch này? Số dư và thống kê liên quan sẽ được tự động cập nhật lại.',
      confirmText: 'Xóa giao dịch',
      isDestructive: true,
    );

    if (!confirmed || !context.mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final txProvider = Provider.of<TransactionProvider>(context, listen: false);
    final budgetProvider = Provider.of<BudgetProvider>(context, listen: false);

    final success = await txProvider.deleteTransaction(transaction.id!, auth.currentUserId!);
    if (auth.currentUserId != null) {
      await budgetProvider.loadBudgets(auth.currentUserId!);
    }

    if (!context.mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa giao dịch thành công.'),
          backgroundColor: AppColors.income,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(txProvider.errorMessage ?? 'Xóa giao dịch thất bại.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.isIncome;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết giao dịch'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Chỉnh sửa',
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => AddEditTransactionScreen(transaction: transaction),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            tooltip: 'Xóa',
            onPressed: () => _handleDelete(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Header Card với Icon và Số tiền
            CustomCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: transaction.colorData.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      transaction.iconData,
                      size: 44,
                      color: transaction.colorData,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    transaction.categoryName ?? (isIncome ? 'Thu nhập' : 'Chi tiêu'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${isIncome ? '+' : '-'}${CurrencyFormat.formatWithSymbol(transaction.amount)}',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: isIncome ? AppColors.income : AppColors.expense,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: (isIncome ? AppColors.income : AppColors.expense).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isIncome ? 'Giao dịch Thu nhập' : 'Giao dịch Chi tiêu',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isIncome ? AppColors.income : AppColors.expense,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Chi tiết thông tin
            CustomCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  _buildDetailRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Thời gian giao dịch',
                    value: DateFormatters.formatDateTime(transaction.dateTime),
                    isDark: isDark,
                  ),
                  const Divider(height: 24),
                  _buildDetailRow(
                    icon: Icons.notes_rounded,
                    label: 'Ghi chú',
                    value: (transaction.note != null && transaction.note!.isNotEmpty)
                        ? transaction.note!
                        : 'Không có ghi chú',
                    isDark: isDark,
                  ),
                  const Divider(height: 24),
                  _buildDetailRow(
                    icon: Icons.tag_rounded,
                    label: 'Mã giao dịch',
                    value: '#${transaction.id}',
                    isDark: isDark,
                  ),
                  const Divider(height: 24),
                  _buildDetailRow(
                    icon: Icons.access_time_rounded,
                    label: 'Tạo lúc',
                    value: DateFormatters.formatDateTime(
                      DateFormatters.parseIso(transaction.createdAt),
                    ),
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Nút Thao tác
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => _handleDelete(context),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Xóa giao dịch'),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => AddEditTransactionScreen(transaction: transaction),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Chỉnh sửa'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

