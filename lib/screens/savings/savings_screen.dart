import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_format.dart';
import '../../core/utils/date_formatters.dart';
import '../../models/savings_goal_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/savings_provider.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/custom_card.dart';
import '../../widgets/empty_state_view.dart';
import 'add_contribution_dialog.dart';
import 'add_edit_savings_goal_screen.dart';

class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentUserId != null) {
        Provider.of<SavingsProvider>(context, listen: false).loadGoals(auth.currentUserId!);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleDeleteGoal(SavingsGoalModel goal) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Xóa mục tiêu',
      content: 'Bạn có chắc chắn muốn xóa mục tiêu "${goal.name}" và toàn bộ lịch sử đóng góp liên quan?',
      confirmText: 'Xóa mục tiêu',
      isDestructive: true,
    );

    if (!confirmed || !mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final savingsProvider = Provider.of<SavingsProvider>(context, listen: false);

    final success = await savingsProvider.deleteGoal(goal.id!, auth.currentUserId!);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa mục tiêu tiết kiệm.'),
          backgroundColor: AppColors.income,
        ),
      );
    }
  }

  void _showContributionsHistory(SavingsGoalModel goal) {
    final savingsProvider = Provider.of<SavingsProvider>(context, listen: false);
    savingsProvider.loadContributions(goal.id!);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Consumer<SavingsProvider>(
        builder: (context, provider, _) {
          final list = provider.getContributionsForGoal(goal.id!);

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Lịch sử góp tiền: ${goal.name}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Tổng đã tích lũy: ${CurrencyFormat.formatVN(goal.savedAmount)} / ${CurrencyFormat.formatVN(goal.targetAmount)}',
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const Divider(height: 20),

                if (list.isEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: Text('Chưa có khoản đóng góp nào.', style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                ] else ...[
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.45,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = list[index];
                        final date = DateFormatters.parseIso(item.contributionDate);

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.income.withOpacity(0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.add, color: AppColors.income, size: 20),
                          ),
                          title: Text(
                            '+${CurrencyFormat.formatVN(item.amount)}',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.income),
                          ),
                          subtitle: Text(
                            item.note != null && item.note!.isNotEmpty
                                ? '${item.note!} • ${DateFormatters.formatDateTime(date)}'
                                : DateFormatters.formatDateTime(date),
                            style: const TextStyle(fontSize: 12),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final savingsProvider = Provider.of<SavingsProvider>(context);
    final inProgressGoals = savingsProvider.inProgressGoals;
    final completedGoals = savingsProvider.completedGoals;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mục tiêu tiết kiệm'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: 'Đang thực hiện (${inProgressGoals.length})'),
            Tab(text: 'Đã hoàn thành (${completedGoals.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddEditSavingsGoalScreen()),
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Mục tiêu mới'),
      ),
      body: savingsProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildGoalList(inProgressGoals, isCompletedTab: false),
                _buildGoalList(completedGoals, isCompletedTab: true),
              ],
            ),
    );
  }

  Widget _buildGoalList(List<SavingsGoalModel> list, {required bool isCompletedTab}) {
    if (list.isEmpty) {
      return EmptyStateView(
        icon: Icons.savings_outlined,
        title: isCompletedTab ? 'Chưa có mục tiêu nào hoàn thành' : 'Chưa có mục tiêu tiết kiệm',
        message: isCompletedTab
            ? 'Hãy kiên trì đóng góp để hoàn thành mục tiêu đầu tiên của bạn!'
            : 'Đặt ra các mục tiêu (mua sắm, du lịch, quỹ dự phòng) để tạo động lực tích lũy tài chính.',
        buttonText: isCompletedTab ? null : 'Tạo mục tiêu đầu tiên',
        onButtonPressed: isCompletedTab
            ? null
            : () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddEditSavingsGoalScreen()),
                );
              },
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (ctx, index) {
        final goal = list[index];
        return _buildGoalCard(goal, isCompletedTab);
      },
    );
  }

  Widget _buildGoalCard(SavingsGoalModel goal, bool isCompleted) {
    return CustomCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (isCompleted ? AppColors.income : AppColors.primary).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCompleted ? Icons.check_circle_rounded : Icons.savings_rounded,
                  color: isCompleted ? AppColors.income : AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hạn chót: ${DateFormatters.formatDate(DateTime.tryParse(goal.deadline) ?? DateTime.now())} '
                      '(${goal.daysRemaining > 0 ? "Còn ${goal.daysRemaining} ngày" : "Đã đến hạn"})',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
                onSelected: (val) {
                  if (val == 'edit') {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AddEditSavingsGoalScreen(goal: goal),
                      ),
                    );
                  } else if (val == 'history') {
                    _showContributionsHistory(goal);
                  } else if (val == 'delete') {
                    _handleDeleteGoal(goal);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'history',
                    child: Row(
                      children: [
                        Icon(Icons.history_rounded, size: 20),
                        SizedBox(width: 8),
                        Text('Lịch sử góp tiền'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 20),
                        SizedBox(width: 8),
                        Text('Sửa mục tiêu'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
                        SizedBox(width: 8),
                        Text('Xóa mục tiêu', style: TextStyle(color: AppColors.danger)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Thanh Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: goal.progressPercent,
              minHeight: 10,
              backgroundColor: Colors.grey.withOpacity(0.18),
              valueColor: AlwaysStoppedAnimation<Color>(
                isCompleted ? AppColors.income : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Tiến độ số tiền & phần trăm
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Đã tích lũy: ${CurrencyFormat.formatVN(goal.savedAmount)}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              Text(
                '${goal.progressPercentInt}%',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isCompleted ? AppColors.income : AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mục tiêu: ${CurrencyFormat.formatVN(goal.targetAmount)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Text(
                'Còn thiếu: ${CurrencyFormat.formatVN(goal.remainingAmount)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Nút góp tiền nhanh & xem lịch sử
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showContributionsHistory(goal),
                  icon: const Icon(Icons.history_rounded, size: 18),
                  label: const Text('Lịch sử'),
                ),
              ),
              if (!isCompleted) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.income,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      AddContributionDialog.show(context, goal: goal);
                    },
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Góp tiền'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

