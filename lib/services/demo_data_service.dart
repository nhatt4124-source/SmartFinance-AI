import 'package:sqflite/sqflite.dart';
import '../core/constants/app_constants.dart';
import '../core/database/database_helper.dart';
import '../core/utils/date_formatters.dart';

class DemoDataService {
  final DatabaseHelper _dbHelper;

  DemoDataService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Tạo dữ liệu mẫu sinh động cho tài khoản người dùng
  Future<void> seedDemoData(int userId) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final currentYear = now.year;
    final currentMonth = now.month;

    // Lấy ID các danh mục mặc định để map
    final catList = await db.query('categories');
    final Map<String, int> catMap = {};
    for (final c in catList) {
      catMap[c['name'] as String] = c['id'] as int;
    }

    final idSalary = catMap['Lương'] ?? 1;
    final idBonus = catMap['Thưởng'] ?? 2;
    final idFood = catMap['Ăn uống'] ?? 6;
    final idShopping = catMap['Mua sắm'] ?? 7;
    final idTransport = catMap['Di chuyển'] ?? 8;
    final idHousing = catMap['Nhà ở'] ?? 9;
    final idEducation = catMap['Học tập'] ?? 10;
    final idEntertainment = catMap['Giải trí'] ?? 11;
    final idBills = catMap['Hóa đơn'] ?? 13;

    await db.transaction((txn) async {
      // 1. Thêm các giao dịch tháng hiện tại
      final List<Map<String, dynamic>> demoTransactions = [
        // Thu nhập tháng này
        {
          'user_id': userId,
          'category_id': idSalary,
          'type': AppConstants.typeIncome,
          'amount': 22000000,
          'note': 'Nhận lương chuyển khoản công ty',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 5, 9, 30)),
          'created_at': DateFormatters.toIsoString(now),
        },
        {
          'user_id': userId,
          'category_id': idBonus,
          'type': AppConstants.typeIncome,
          'amount': 3500000,
          'note': 'Thưởng dự án hoàn thành xuất sắc',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 12, 16, 00)),
          'created_at': DateFormatters.toIsoString(now),
        },

        // Chi tiêu tháng này
        {
          'user_id': userId,
          'category_id': idHousing,
          'type': AppConstants.typeExpense,
          'amount': 4500000,
          'note': 'Tiền thuê căn hộ tháng này',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 2, 8, 0)),
          'created_at': DateFormatters.toIsoString(now),
        },
        {
          'user_id': userId,
          'category_id': idBills,
          'type': AppConstants.typeExpense,
          'amount': 850000,
          'note': 'Tiền điện nước và internet cáp quang',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 4, 14, 20)),
          'created_at': DateFormatters.toIsoString(now),
        },
        {
          'user_id': userId,
          'category_id': idFood,
          'type': AppConstants.typeExpense,
          'amount': 1850000,
          'note': 'Đi siêu thị mua thực phẩm 2 tuần',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 6, 18, 45)),
          'created_at': DateFormatters.toIsoString(now),
        },
        {
          'user_id': userId,
          'category_id': idTransport,
          'type': AppConstants.typeExpense,
          'amount': 300000,
          'note': 'Đổ xăng xe máy và bảo dưỡng',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 8, 10, 15)),
          'created_at': DateFormatters.toIsoString(now),
        },
        {
          'user_id': userId,
          'category_id': idShopping,
          'type': AppConstants.typeExpense,
          'amount': 1450000,
          'note': 'Mua giày thể thao mới',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 10, 20, 10)),
          'created_at': DateFormatters.toIsoString(now),
        },
        {
          'user_id': userId,
          'category_id': idFood,
          'type': AppConstants.typeExpense,
          'amount': 650000,
          'note': 'Ăn tối liên hoan cùng nhóm bạn',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 13, 19, 30)),
          'created_at': DateFormatters.toIsoString(now),
        },
        {
          'user_id': userId,
          'category_id': idEducation,
          'type': AppConstants.typeExpense,
          'amount': 1200000,
          'note': 'Khóa học Flutter & AI nâng cao trên Udemy',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 14, 21, 0)),
          'created_at': DateFormatters.toIsoString(now),
        },
        {
          'user_id': userId,
          'category_id': idEntertainment,
          'type': AppConstants.typeExpense,
          'amount': 450000,
          'note': 'Xem phim rạp chiếu CGV cuối tuần',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 15, 21, 30)),
          'created_at': DateFormatters.toIsoString(now),
        },
        {
          'user_id': userId,
          'category_id': idFood,
          'type': AppConstants.typeExpense,
          'amount': 420000,
          'note': 'Ăn trưa và cà phê công sở',
          'transaction_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 16, 12, 15)),
          'created_at': DateFormatters.toIsoString(now),
        },
      ];

      for (final tx in demoTransactions) {
        await txn.insert('transactions', tx);
      }

      // 2. Thêm ngân sách tháng hiện tại
      final List<Map<String, dynamic>> demoBudgets = [
        {
          'user_id': userId,
          'category_id': idFood,
          'amount': 3500000, // Đã chi ~2.920.000 -> ~83% (Cảnh báo vàng!)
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
          'amount': 1500000, // Đã chi 1.450.000 -> 96% (Cảnh báo sát nút!)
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

      for (final b in demoBudgets) {
        await txn.insert('budgets', b, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      // 3. Thêm mục tiêu tiết kiệm
      final deadlineGoal1 = DateTime(currentYear, currentMonth + 3, 28).toIso8601String().substring(0, 10);
      final goalId1 = await txn.insert('savings_goals', {
        'user_id': userId,
        'name': 'Mua Laptop Học Tập & Đồ Họa',
        'target_amount': 25000000,
        'saved_amount': 15000000,
        'start_date': DateTime(currentYear, currentMonth - 2, 1).toIso8601String().substring(0, 10),
        'deadline': deadlineGoal1,
        'status': AppConstants.goalInProgress,
      });

      // Lịch sử đóng góp goal 1
      await txn.insert('savings_contributions', {
        'goal_id': goalId1,
        'amount': 7000000,
        'contribution_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth - 2, 10)),
        'note': 'Trích tiền tiết kiệm tháng đầu',
      });
      await txn.insert('savings_contributions', {
        'goal_id': goalId1,
        'amount': 5000000,
        'contribution_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth - 1, 10)),
        'note': 'Trích tiền lương tháng trước',
      });
      await txn.insert('savings_contributions', {
        'goal_id': goalId1,
        'amount': 3000000,
        'contribution_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 7)),
        'note': 'Trích từ tiền thưởng dự án',
      });

      final deadlineGoal2 = DateTime(currentYear + 1, 6, 30).toIso8601String().substring(0, 10);
      final goalId2 = await txn.insert('savings_goals', {
        'user_id': userId,
        'name': 'Quỹ Khẩn Cấp Dự Phòng',
        'target_amount': 12000000,
        'saved_amount': 4000000,
        'start_date': DateTime(currentYear, currentMonth - 1, 1).toIso8601String().substring(0, 10),
        'deadline': deadlineGoal2,
        'status': AppConstants.goalInProgress,
      });

      await txn.insert('savings_contributions', {
        'goal_id': goalId2,
        'amount': 4000000,
        'contribution_date': DateFormatters.toIsoString(DateTime(currentYear, currentMonth, 8)),
        'note': 'Khoản gửi ban đầu',
      });
    });
  }
}

