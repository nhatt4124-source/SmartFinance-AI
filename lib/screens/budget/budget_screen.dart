import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_format.dart';
import '../../models/budget_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/custom_card.dart';
import '../../widgets/empty_state_view.dart';
import 'add_edit_budget_dialog.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  late int _currentMonth;
  late int _currentYear;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonth = now.month;
    _currentYear = now.year;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBudgets();
    });
  }

  void _loadBudgets() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.currentUserId != null) {
      Provider.of<BudgetProvider>(context, listen: false).loadBudgets(
        auth.currentUserId!,
        month: _currentMonth,
        year: _currentYear,
      );
    }
  }

  void _previousMonth() {
    setState(() {
      if (_currentMonth == 1) {
        _currentMonth = 12;
        _currentYear--;
      } else {
        _currentMonth--;
      }
    });
    _loadBudgets();
  }

  void _nextMonth() {
    setState(() {
      if (_currentMonth == 12) {
        _currentMonth = 1;
        _currentYear++;
      } else {
        _currentMonth++;
      }
    });
    _loadBudgets();
  }

  Future<void> _handleDelete(BudgetModel budget) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Xóa ngân sách',
      content: 'Bạn có chắc chắn muốn xóa ngân sách danh mục "${budget.categoryName}" tháng $_currentMonth/$_currentYear?',
      confirmText: 'Xóa ngân sách',
      isDestructive: true,
    );

    if (!confirmed || !mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final budgetProvider = Provider.of<BudgetProvider>(context, listen: false);

    final success = await budgetProvider.deleteBudget(budget.id!, auth.currentUserId!);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa ngân sách thành công.'),
          backgroundColor: AppColors.income,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = Provider.of<BudgetProvider>(context);
    final budgets = budgetProvider.budgets;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý ngân sách'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          AddEditBudgetDialog.show(
            context,
            month: _currentMonth,
            year: _currentYear,
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm ngân sách'),
      ),
      body: Column(
        children: [
          // 1. Selector chọn Tháng / Năm
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: _previousMonth,
                ),
                Text(
                  'Tháng $_currentMonth/$_currentYear',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: _nextMonth,
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: budgetProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () async => _loadBudgets(),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 2. Thẻ Tổng quan Ngân sách tháng
                          CustomCard(
                            gradient: AppColors.cardGradient,
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Tổng ngân sách tháng',
                                      style: TextStyle(color: Colors.white70, fontSize: 14),
                                    ),
                                    Text(
                                      '${(budgetProvider.overallPercent * 100).round()}% đã dùng',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  CurrencyFormat.formatVN(budgetProvider.totalBudget),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: budgetProvider.overallPercent.clamp(0.0, 1.0),
                                    minHeight: 10,
                                    backgroundColor: Colors.white.withOpacity(0.25),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      budgetProvider.overallPercent >= 1.0
                                          ? AppColors.danger
                                          : (budgetProvider.overallPercent >= 0.8
                                              ? AppColors.warning
                                              : Colors.white),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Đã chi: ${CurrencyFormat.formatVN(budgetProvider.totalSpent)}',
                                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                                    ),
                                    Text(
                                      'Còn lại: ${CurrencyFormat.formatVN(budgetProvider.totalRemaining)}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 3. Tiêu đề danh sách danh mục
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Ngân sách theo danh mục',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${budgets.length} danh mục',
                                style: const TextStyle(fontSize: 13, color: Colors.grey),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // 4. Danh sách các card ngân sách
                          if (budgets.isEmpty) ...[
                            EmptyStateView(
                              icon: Icons.pie_chart_outline_rounded,
                              title: 'Chưa có ngân sách cho tháng này',
                              message: 'Hãy lập ngân sách để kiểm soát chi tiêu các danh mục hiệu quả hơn!',
                              buttonText: 'Thiết lập ngân sách ngay',
                              onButtonPressed: () {
                                AddEditBudgetDialog.show(
                                  context,
                                  month: _currentMonth,
                                  year: _currentYear,
                                );
                              },
                            ),
                          ] else ...[
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: budgets.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (ctx, index) {
                                final b = budgets[index];
                                return _buildBudgetCard(b, isDark);
                              },
                            ),
                          ],

                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetCard(BudgetModel b, bool isDark) {
    Color progressColor;
    if (b.isExceeded) {
      progressColor = AppColors.danger;
    } else if (b.isWarning) {
      progressColor = AppColors.warning;
    } else {
      progressColor = AppColors.income;
    }

    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: b.colorData.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(b.iconData, color: b.colorData, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.categoryName ?? 'Danh mục',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hạn mức: ${CurrencyFormat.formatVN(b.amount)}',
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
                onSelected: (val) {
                  if (val == 'edit') {
                    AddEditBudgetDialog.show(
                      context,
                      budget: b,
                      month: _currentMonth,
                      year: _currentYear,
                    );
                  } else if (val == 'delete') {
                    _handleDelete(b);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 20),
                        SizedBox(width: 8),
                        Text('Sửa hạn mức'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
                        SizedBox(width: 8),
                        Text('Xóa ngân sách', style: TextStyle(color: AppColors.danger)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Thanh tiến độ
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: b.percentSpent.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.grey.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
          const SizedBox(height: 10),

          // Số tiền đã dùng vs còn lại
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Đã chi: ${CurrencyFormat.formatVN(b.spentAmount)} (${b.percentSpentInt}%)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: progressColor,
                ),
              ),
              Text(
                b.remainingAmount >= 0
                    ? 'Còn: ${CurrencyFormat.formatVN(b.remainingAmount)}'
                    : 'Vượt: ${CurrencyFormat.formatVN(b.remainingAmount.abs())}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: b.remainingAmount < 0 ? AppColors.danger : Colors.grey,
                ),
              ),
            ],
          ),

          // Cảnh báo nếu >= 80% hoặc vượt 100%
          if (b.isExceeded || b.isWarning) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: progressColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 18, color: progressColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      b.isExceeded
                          ? 'Bạn đã vượt ${b.percentSpentInt}% ngân sách ${b.categoryName} trong tháng này!'
                          : 'Bạn đã sử dụng ${b.percentSpentInt}% ngân sách ${b.categoryName} trong tháng này.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: progressColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

