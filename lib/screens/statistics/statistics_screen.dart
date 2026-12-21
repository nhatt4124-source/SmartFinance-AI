import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/default_categories.dart';
import '../../core/utils/currency_format.dart';
import '../../models/ai_insight_model.dart';
import '../../providers/ai_analytics_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_card.dart';
import '../../widgets/empty_state_view.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late int _selectedMonth;
  late int _selectedYear;
  int _touchedPieIndex = -1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    final now = DateTime.now();
    _selectedMonth = now.month;
    _selectedYear = now.year;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.currentUserId != null) {
      Provider.of<AIAnalyticsProvider>(context, listen: false).loadAnalytics(
        auth.currentUserId!,
        month: _selectedMonth,
        year: _selectedYear,
      );
    }
  }

  void _prevMonth() {
    setState(() {
      if (_selectedMonth == 1) {
        _selectedMonth = 12;
        _selectedYear--;
      } else {
        _selectedMonth--;
      }
    });
    _loadData();
  }

  void _nextMonth() {
    setState(() {
      if (_selectedMonth == 12) {
        _selectedMonth = 1;
        _selectedYear++;
      } else {
        _selectedMonth++;
      }
    });
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final analytics = Provider.of<AIAnalyticsProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Báo cáo & Thống kê'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Danh mục'),
            Tab(text: 'So sánh Thu-Chi'),
            Tab(text: 'Biến động ngày'),
            Tab(text: 'Phân tích AI'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Selector Tháng / Năm
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: _prevMonth,
                ),
                Text(
                  'Tháng $_selectedMonth/$_selectedYear',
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
            child: analytics.isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildCategoryPieTab(analytics, isDark),
                      _buildIncomeExpenseBarTab(analytics, isDark),
                      _buildDailyLineTab(analytics, isDark),
                      _buildAIInsightsTab(analytics, isDark),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // 1. Tab Biểu đồ tròn Tỷ lệ Chi tiêu theo Danh mục
  Widget _buildCategoryPieTab(AIAnalyticsProvider analytics, bool isDark) {
    final list = analytics.categorySpendings;

    if (list.isEmpty) {
      return const EmptyStateView(
        icon: Icons.pie_chart_outline_rounded,
        title: 'Chưa có chi tiêu trong tháng này',
        message: 'Thêm giao dịch chi tiêu để xem phân tích biểu đồ tròn tỷ lệ.',
      );
    }

    final totalExpense = analytics.periodExpense;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tóm tắt thu chi nhanh
          _buildSummaryCards(analytics),
          const SizedBox(height: 20),

          // Biểu đồ tròn fl_chart PieChart
          CustomCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text(
                  'Cơ cấu chi tiêu theo danh mục',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 220,
                  child: PieChart(
                    PieChartData(
                      pieTouchData: PieTouchData(
                        touchCallback: (event, pieTouchResponse) {
                          setState(() {
                            if (!event.isInterestedForInteractions ||
                                pieTouchResponse == null ||
                                pieTouchResponse.touchedSection == null) {
                              _touchedPieIndex = -1;
                              return;
                            }
                            _touchedPieIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                          });
                        },
                      ),
                      borderData: FlBorderData(show: false),
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: List.generate(list.length, (i) {
                        final isTouched = i == _touchedPieIndex;
                        final fontSize = isTouched ? 16.0 : 12.0;
                        final radius = isTouched ? 85.0 : 75.0;
                        final item = list[i];
                        final amount = item['total_amount'] as int;
                        final percent = totalExpense > 0 ? (amount / totalExpense) * 100 : 0.0;
                        final color = DefaultCategories.parseColor(item['category_color'] as String);

                        return PieChartSectionData(
                          color: color,
                          value: amount.toDouble(),
                          title: '${percent.round()}%',
                          radius: radius,
                          titleStyle: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Top 5 danh mục chi tiêu nhiều nhất
          const Text(
            'Chi tiết danh mục chi tiêu',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (ctx, index) {
              final item = list[index];
              final amount = item['total_amount'] as int;
              final percent = totalExpense > 0 ? (amount / totalExpense) * 100 : 0.0;
              final color = DefaultCategories.parseColor(item['category_color'] as String);
              final icon = DefaultCategories.getIconData(item['category_icon'] as String);

              return CustomCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['category_name'] as String,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (percent / 100).clamp(0.0, 1.0),
                              minHeight: 5,
                              backgroundColor: Colors.grey.withOpacity(0.15),
                              valueColor: AlwaysStoppedAnimation<Color>(color),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          CurrencyFormat.formatVN(amount),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          '${percent.toStringAsFixed(1)}%',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // 2. Tab So sánh Thu nhập vs Chi tiêu theo các tháng trong năm (BarChart)
  Widget _buildIncomeExpenseBarTab(AIAnalyticsProvider analytics, bool isDark) {
    final history = analytics.monthlyHistory;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'So sánh Thu - Chi năm $_selectedYear',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Row(
                      children: [
                        _buildLegendItem(AppColors.income, 'Thu'),
                        const SizedBox(width: 12),
                        _buildLegendItem(AppColors.expense, 'Chi'),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 260,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: _calculateMaxBarY(history),
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final month = group.x.toInt() + 1;
                            final isIncomeRod = rodIndex == 0;
                            return BarTooltipItem(
                              'Tháng $month\n${isIncomeRod ? "Thu: " : "Chi: "}${CurrencyFormat.formatVN(rod.toY.toInt())}',
                              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, meta) {
                              final m = val.toInt() + 1;
                              if (m % 2 == 1 || m == 12) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text('T$m', style: const TextStyle(fontSize: 11)),
                                );
                              }
                              return const SizedBox();
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 45,
                            getTitlesWidget: (val, meta) {
                              return Text(
                                CurrencyFormat.formatCompact(val.toInt()),
                                style: const TextStyle(fontSize: 10, color: Colors.grey),
                              );
                            },
                          ),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (val) => FlLine(
                          color: Colors.grey.withOpacity(0.15),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(12, (i) {
                        final item = history.length > i ? history[i] : {'income': 0, 'expense': 0};
                        final inc = (item['income'] as int).toDouble();
                        final exp = (item['expense'] as int).toDouble();

                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: inc,
                              color: AppColors.income,
                              width: 8,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            BarChartRodData(
                              toY: exp,
                              color: AppColors.expense,
                              width: 8,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3. Tab Biến động chi tiêu theo ngày trong tháng (LineChart)
  Widget _buildDailyLineTab(AIAnalyticsProvider analytics, bool isDark) {
    final daily = analytics.dailySpendings;
    final daysInMonth = DateTime(_selectedYear, _selectedMonth + 1, 0).day;

    final List<FlSpot> spots = [];
    double maxDaily = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final val = (daily[d] ?? 0).toDouble();
      if (val > maxDaily) maxDaily = val;
      spots.add(FlSpot(d.toDouble(), val));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Biến động chi tiêu theo từng ngày',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 240,
                  child: LineChart(
                    LineChartData(
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((s) {
                              return LineTooltipItem(
                                'Ngày ${s.x.toInt()}\nChi: ${CurrencyFormat.formatVN(s.y.toInt())}',
                                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              );
                            }).toList();
                          },
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (val) => FlLine(
                          color: Colors.grey.withOpacity(0.15),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 5,
                            getTitlesWidget: (val, meta) {
                              final d = val.toInt();
                              if (d >= 1 && d <= daysInMonth) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text('$d', style: const TextStyle(fontSize: 11)),
                                );
                              }
                              return const SizedBox();
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 45,
                            getTitlesWidget: (val, meta) {
                              return Text(
                                CurrencyFormat.formatCompact(val.toInt()),
                                style: const TextStyle(fontSize: 10, color: Colors.grey),
                              );
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      minX: 1,
                      maxX: daysInMonth.toDouble(),
                      minY: 0,
                      maxY: maxDaily > 0 ? maxDaily * 1.2 : 1000000,
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          color: AppColors.primary,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.primary.withOpacity(0.15),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 4. Tab Trợ lý Phân tích Thông minh (SmartFinance AI Insights)
  Widget _buildAIInsightsTab(AIAnalyticsProvider analytics, bool isDark) {
    final insights = analytics.insights;
    final health = analytics.healthScore;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner Giới thiệu Module Phân tích Offline
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: AppColors.aiBadgeGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.psychology_rounded, color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'SmartFinance AI Engine',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Phân tích thống kê & quy tắc tài chính cá nhân thông minh (Hoạt động Offline)',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Card Điểm số Sức khỏe Tài chính
          if (health != null) ...[
            CustomCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Điểm Sức Khỏe Tài Chính',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getScoreColor(health.score).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          health.status,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _getScoreColor(health.score),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        '${health.score}',
                        style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.bold,
                          color: _getScoreColor(health.score),
                        ),
                      ),
                      const Text('/100', style: TextStyle(fontSize: 18, color: Colors.grey)),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Text(
                          health.description,
                          style: const TextStyle(fontSize: 13, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Danh sách các Insights & Gợi ý từ AI
          const Text(
            'Gợi ý & Dự báo thông minh',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          if (insights.isEmpty) ...[
            const CustomCard(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('Chưa có đủ dữ liệu để tạo phân tích chuyên sâu.'),
              ),
            ),
          ] else ...[
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: insights.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, index) {
                final item = insights[index];
                return _buildInsightCard(item, isDark);
              },
            ),
          ],

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildInsightCard(AIInsightModel item, bool isDark) {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(item.iconData, color: item.color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              if (item.metricValue != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: item.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.metricValue!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: item.color,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.message,
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),
          if (item.suggestion != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.suggestion!,
                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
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

  Widget _buildSummaryCards(AIAnalyticsProvider analytics) {
    return Row(
      children: [
        Expanded(
          child: CustomCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tổng thu', style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormat.formatVN(analytics.periodIncome),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.income),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: CustomCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tổng chi', style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormat.formatVN(analytics.periodExpense),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.expense),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: CustomCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Chênh lệch', style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormat.formatVN(analytics.periodNet),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: analytics.periodNet >= 0 ? AppColors.income : AppColors.danger,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  double _calculateMaxBarY(List<Map<String, dynamic>> history) {
    double max = 0;
    for (final item in history) {
      final inc = (item['income'] as int).toDouble();
      final exp = (item['expense'] as int).toDouble();
      if (inc > max) max = inc;
      if (exp > max) max = exp;
    }
    return max > 0 ? max * 1.2 : 10000000;
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return AppColors.income;
    if (score >= 60) return AppColors.warning;
    return AppColors.danger;
  }
}

