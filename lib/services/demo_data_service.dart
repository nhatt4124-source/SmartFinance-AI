import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/date_formatters.dart';

class DemoDataService {
  SupabaseClient get _client => Supabase.instance.client;

  /// Tạo dữ liệu mẫu sinh động cho tài khoản người dùng trên Supabase
  Future<void> seedDemoData(String userId) async {
    final now = DateTime.now();
    final currentYear = now.year;
    final currentMonth = now.month;

    // Lấy ID các danh mục mặc định để map
    final List<dynamic> catList = await _client
        .from('categories')
        .select('id, name')
        .or('user_id.is.null,user_id.eq.$userId');

    if (catList.isEmpty) {
      throw Exception(
        'Chưa có danh mục mặc định trên Supabase. Vui lòng chạy file supabase_schema.sql trong SQL Editor trước.',
      );
    }

    final Map<String, int> catMap = {};
    for (final c in catList) {
      catMap[c['name'] as String] = (c['id'] as num).toInt();
    }

    final firstId = (catList.first['id'] as num).toInt();
    final idSalary = catMap['Lương'] ?? firstId;
    final idBonus = catMap['Thưởng'] ?? firstId;
    final idFood = catMap['Ăn uống'] ?? firstId;
    final idShopping = catMap['Mua sắm'] ?? firstId;
    final idTransport = catMap['Di chuyển'] ?? firstId;
    final idHousing = catMap['Nhà ở'] ?? firstId;
    final idEducation = catMap['Học tập'] ?? firstId;
    final idEntertainment = catMap['Giải trí'] ?? firstId;
    final idBills = catMap['Hóa đơn'] ?? firstId;

    // 1. Thêm các giao dịch tháng hiện tại
    final List<Map<String, dynamic>> demoTransactions = [
      {
        'user_id': userId,
        'category_id': idSalary,
        'type': AppConstants.typeIncome,
        'amount': 22000000,
        'note': 'Nhận lương chuyển khoản công ty',
        'transaction_date': DateTime(currentYear, currentMonth, 5, 9, 30).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idBonus,
        'type': AppConstants.typeIncome,
        'amount': 3500000,
        'note': 'Thưởng dự án hoàn thành xuất sắc',
        'transaction_date': DateTime(currentYear, currentMonth, 12, 16, 0).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idHousing,
        'type': AppConstants.typeExpense,
        'amount': 4500000,
        'note': 'Tiền thuê căn hộ tháng này',
        'transaction_date': DateTime(currentYear, currentMonth, 2, 8, 0).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idBills,
        'type': AppConstants.typeExpense,
        'amount': 850000,
        'note': 'Tiền điện nước và internet cáp quang',
        'transaction_date': DateTime(currentYear, currentMonth, 4, 14, 20).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idFood,
        'type': AppConstants.typeExpense,
        'amount': 1850000,
        'note': 'Đi siêu thị mua thực phẩm 2 tuần',
        'transaction_date': DateTime(currentYear, currentMonth, 6, 18, 45).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idTransport,
        'type': AppConstants.typeExpense,
        'amount': 300000,
        'note': 'Đổ xăng xe máy và bảo dưỡng',
        'transaction_date': DateTime(currentYear, currentMonth, 8, 10, 15).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idShopping,
        'type': AppConstants.typeExpense,
        'amount': 1450000,
        'note': 'Mua giày thể thao mới',
        'transaction_date': DateTime(currentYear, currentMonth, 10, 20, 10).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idFood,
        'type': AppConstants.typeExpense,
        'amount': 650000,
        'note': 'Ăn tối liên hoan cùng nhóm bạn',
        'transaction_date': DateTime(currentYear, currentMonth, 13, 19, 30).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idEducation,
        'type': AppConstants.typeExpense,
        'amount': 1200000,
        'note': 'Khóa học Flutter & AI nâng cao trên Udemy',
        'transaction_date': DateTime(currentYear, currentMonth, 14, 21, 0).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idEntertainment,
        'type': AppConstants.typeExpense,
        'amount': 450000,
        'note': 'Xem phim rạp chiếu CGV cuối tuần',
        'transaction_date': DateTime(currentYear, currentMonth, 15, 21, 30).toIso8601String(),
      },
      {
        'user_id': userId,
        'category_id': idFood,
        'type': AppConstants.typeExpense,
        'amount': 420000,
        'note': 'Ăn trưa và cà phê công sở',
        'transaction_date': DateTime(currentYear, currentMonth, 16, 12, 15).toIso8601String(),
      },
    ];

    await _client.from('transactions').insert(demoTransactions);

    // 2. Thêm ngân sách tháng hiện tại (Upsert tránh trùng)
    final List<Map<String, dynamic>> demoBudgets = [
      {
        'user_id': userId,
        'category_id': idFood,
        'amount': 3500000,
        'month': currentMonth,
        'year': currentYear,
      },
      {
        'user_id': userId,
        'category_id': idHousing,
        'amount': 5000000,
        'month': currentMonth,
        'year': currentYear,
      },
      {
        'user_id': userId,
        'category_id': idShopping,
        'amount': 1500000,
        'month': currentMonth,
        'year': currentYear,
      },
      {
        'user_id': userId,
        'category_id': idEntertainment,
        'amount': 800000,
        'month': currentMonth,
        'year': currentYear,
      },
      {
        'user_id': userId,
        'category_id': idTransport,
        'amount': 600000,
        'month': currentMonth,
        'year': currentYear,
      },
    ];

    await _client
        .from('budgets')
        .upsert(demoBudgets, onConflict: 'user_id,category_id,month,year');

    // 3. Thêm mục tiêu tiết kiệm & đóng góp (Trigger Postgres tự cộng saved_amount)
    final deadlineGoal1 = DateFormatters.toIsoDateOnly(
      DateTime(currentYear, currentMonth + 3, 28),
    );
    final goal1 = await _client
        .from('savings_goals')
        .insert({
          'user_id': userId,
          'name': 'Mua Laptop Học Tập & Đồ Họa',
          'target_amount': 25000000,
          'saved_amount': 0,
          'start_date': DateFormatters.toIsoDateOnly(DateTime(currentYear, currentMonth - 2, 1)),
          'deadline': deadlineGoal1,
          'status': AppConstants.goalInProgress,
        })
        .select('id')
        .single();

    final goalId1 = (goal1['id'] as num).toInt();

    await _client.from('savings_contributions').insert([
      {
        'goal_id': goalId1,
        'user_id': userId,
        'amount': 7000000,
        'contribution_date': DateTime(currentYear, currentMonth - 2, 10).toIso8601String(),
        'note': 'Trích tiền tiết kiệm tháng đầu',
      },
      {
        'goal_id': goalId1,
        'user_id': userId,
        'amount': 5000000,
        'contribution_date': DateTime(currentYear, currentMonth - 1, 10).toIso8601String(),
        'note': 'Trích tiền lương tháng trước',
      },
      {
        'goal_id': goalId1,
        'user_id': userId,
        'amount': 3000000,
        'contribution_date': DateTime(currentYear, currentMonth, 7).toIso8601String(),
        'note': 'Trích từ tiền thưởng dự án',
      },
    ]);

    final deadlineGoal2 = DateFormatters.toIsoDateOnly(
      DateTime(currentYear + 1, 6, 30),
    );
    final goal2 = await _client
        .from('savings_goals')
        .insert({
          'user_id': userId,
          'name': 'Quỹ Khẩn Cấp Dự Phòng',
          'target_amount': 12000000,
          'saved_amount': 0,
          'start_date': DateFormatters.toIsoDateOnly(DateTime(currentYear, currentMonth - 1, 1)),
          'deadline': deadlineGoal2,
          'status': AppConstants.goalInProgress,
        })
        .select('id')
        .single();

    final goalId2 = (goal2['id'] as num).toInt();

    await _client.from('savings_contributions').insert({
      'goal_id': goalId2,
      'user_id': userId,
      'amount': 4000000,
      'contribution_date': DateTime(currentYear, currentMonth, 8).toIso8601String(),
      'note': 'Khoản gửi ban đầu',
    });
  }
}
