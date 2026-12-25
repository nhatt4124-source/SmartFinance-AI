import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/currency_format.dart';
import '../../core/utils/date_formatters.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/custom_card.dart';
import '../../widgets/empty_state_view.dart';
import 'add_edit_transaction_screen.dart';
import 'transaction_detail_screen.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  final _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentUserId != null) {
        Provider.of<CategoryProvider>(context, listen: false).loadCategories(auth.currentUserId!);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.currentUserId == null) return;

    Provider.of<TransactionProvider>(context, listen: false).setFilter(
      userId: auth.currentUserId!,
      searchQuery: query,
    );
  }

  void _showFilterModal() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final txProvider = Provider.of<TransactionProvider>(context, listen: false);
    final catProvider = Provider.of<CategoryProvider>(context, listen: false);
    final userId = auth.currentUserId;
    if (userId == null) return;

    String selectedType = txProvider.filterType;
    int? selectedCategory = txProvider.filterCategoryId;
    String selectedOrder = txProvider.orderBy;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final categories = selectedType == 'all'
              ? catProvider.categories
              : (selectedType == 'income'
                  ? catProvider.incomeCategories
                  : catProvider.expenseCategories);

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              top: 20,
              left: 20,
              right: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Bộ lọc & Sắp xếp',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      onPressed: () {
                        txProvider.resetFilter(userId);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Đặt lại'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Lọc theo loại
                const Text('Loại giao dịch', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('Tất cả')),
                    ButtonSegment(value: AppConstants.typeExpense, label: Text('Chi tiêu')),
                    ButtonSegment(value: AppConstants.typeIncome, label: Text('Thu nhập')),
                  ],
                  selected: {selectedType},
                  onSelectionChanged: (val) {
                    setModalState(() {
                      selectedType = val.first;
                      selectedCategory = null;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Lọc theo Danh mục
                const Text('Danh mục', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<int?>(
                  value: selectedCategory,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    hintText: 'Tất cả danh mục',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tất cả danh mục'),
                    ),
                    ...categories.map(
                      (c) => DropdownMenuItem<int?>(
                        value: c.id,
                        child: Row(
                          children: [
                            Icon(c.iconData, color: c.colorData, size: 20),
                            const SizedBox(width: 8),
                            Text(c.name),
                          ],
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setModalState(() {
                      selectedCategory = val;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Sắp xếp
                const Text('Sắp xếp theo', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Mới nhất'),
                      selected: selectedOrder == 'transaction_date DESC, id DESC',
                      onSelected: (val) {
                        setModalState(() {
                          selectedOrder = 'transaction_date DESC, id DESC';
                        });
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Cũ nhất'),
                      selected: selectedOrder == 'transaction_date ASC, id ASC',
                      onSelected: (val) {
                        setModalState(() {
                          selectedOrder = 'transaction_date ASC, id ASC';
                        });
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Số tiền lớn nhất'),
                      selected: selectedOrder == 'amount DESC',
                      onSelected: (val) {
                        setModalState(() {
                          selectedOrder = 'amount DESC';
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: () {
                    txProvider.setFilter(
                      userId: userId,
                      type: selectedType,
                      categoryId: selectedCategory,
                      orderBy: selectedOrder,
                    );
                    Navigator.pop(ctx);
                  },
                  child: const Text('Áp dụng bộ lọc'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final txProvider = Provider.of<TransactionProvider>(context);
    final userId = auth.currentUserId;
    final transactions = txProvider.transactions;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Tìm theo ghi chú hoặc danh mục...',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
                onChanged: _onSearchChanged,
              )
            : const Text('Lịch sử giao dịch'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchController.clear();
                  _onSearchChanged('');
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            tooltip: 'Bộ lọc',
            onPressed: _showFilterModal,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter pills nhanh: Tất cả / Chi tiêu / Thu nhập
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildQuickFilterChip('Tất cả', 'all', txProvider, userId),
                const SizedBox(width: 8),
                _buildQuickFilterChip('Chi tiêu', AppConstants.typeExpense, txProvider, userId),
                const SizedBox(width: 8),
                _buildQuickFilterChip('Thu nhập', AppConstants.typeIncome, txProvider, userId),
              ],
            ),
          ),
          const Divider(height: 1),

          // Danh sách giao dịch
          Expanded(
            child: txProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : transactions.isEmpty
                    ? EmptyStateView(
                        icon: Icons.receipt_long_outlined,
                        title: 'Không tìm thấy giao dịch nào',
                        message: 'Chưa có dữ liệu giao dịch phù hợp với bộ lọc.',
                        buttonText: 'Thêm giao dịch mới',
                        onButtonPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AddEditTransactionScreen(),
                            ),
                          );
                        },
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          if (userId != null) {
                            await txProvider.loadDashboardData(userId);
                          }
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          itemCount: transactions.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (ctx, index) {
                            final tx = transactions[index];
                            return _buildTransactionCard(tx, isDark);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFilterChip(
    String label,
    String type,
    TransactionProvider txProvider,
    String? userId,
  ) {
    final isSelected = txProvider.filterType == type;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected && userId != null) {
          txProvider.setFilter(userId: userId, type: type);
        }
      },
    );
  }

  Widget _buildTransactionCard(TransactionModel tx, bool isDark) {
    final isIncome = tx.isIncome;

    return CustomCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TransactionDetailScreen(transaction: tx),
          ),
        );
      },
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tx.colorData.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(tx.iconData, color: tx.colorData, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.categoryName ?? (isIncome ? 'Thu nhập' : 'Chi tiêu'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  (tx.note != null && tx.note!.isNotEmpty)
                      ? tx.note!
                      : DateFormatters.formatDateTime(tx.dateTime),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${CurrencyFormat.formatVN(tx.amount)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isIncome ? AppColors.income : AppColors.expense,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormatters.formatFriendlyDate(tx.dateTime),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

