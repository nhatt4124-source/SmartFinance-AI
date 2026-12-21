import '../core/constants/app_constants.dart';
import '../core/database/database_helper.dart';
import '../models/savings_contribution_model.dart';
import '../models/savings_goal_model.dart';

class SavingsRepository {
  final DatabaseHelper _dbHelper;

  SavingsRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Lấy danh sách mục tiêu tiết kiệm
  Future<List<SavingsGoalModel>> getGoals(int userId, {String? status}) async {
    final db = await _dbHelper.database;
    String whereClause = 'user_id = ?';
    List<dynamic> whereArgs = [userId];

    if (status != null) {
      whereClause += ' AND status = ?';
      whereArgs.add(status);
    }

    final results = await db.query(
      'savings_goals',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'status ASC, deadline ASC',
    );

    return results.map((m) => SavingsGoalModel.fromMap(m)).toList();
  }

  /// Lấy chi tiết một mục tiêu
  Future<SavingsGoalModel?> getGoalById(int goalId, int userId) async {
    final db = await _dbHelper.database;
    final results = await db.query(
      'savings_goals',
      where: 'id = ? AND user_id = ?',
      whereArgs: [goalId, userId],
      limit: 1,
    );

    if (results.isEmpty) return null;
    return SavingsGoalModel.fromMap(results.first);
  }

  /// Tạo mục tiêu tiết kiệm mới
  Future<SavingsGoalModel> addGoal(SavingsGoalModel goal) async {
    if (goal.targetAmount <= 0) {
      throw Exception('Số tiền mục tiêu phải lớn hơn 0.');
    }
    if (goal.name.trim().isEmpty) {
      throw Exception('Tên mục tiêu không được để trống.');
    }

    final db = await _dbHelper.database;
    final id = await db.insert('savings_goals', goal.toMap());
    return goal.copyWith(id: id);
  }

  /// Cập nhật thông tin mục tiêu
  Future<void> updateGoal(SavingsGoalModel goal) async {
    if (goal.id == null) {
      throw Exception('Không tìm thấy mục tiêu.');
    }
    if (goal.targetAmount <= 0) {
      throw Exception('Số tiền mục tiêu phải lớn hơn 0.');
    }

    final db = await _dbHelper.database;
    await db.update(
      'savings_goals',
      goal.toMap(),
      where: 'id = ? AND user_id = ?',
      whereArgs: [goal.id, goal.userId],
    );
  }

  /// Xóa mục tiêu tiết kiệm (cascade xóa contributions theo FK)
  Future<void> deleteGoal(int goalId, int userId) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete('savings_contributions', where: 'goal_id = ?', whereArgs: [goalId]);
      final rows = await txn.delete(
        'savings_goals',
        where: 'id = ? AND user_id = ?',
        whereArgs: [goalId, userId],
      );
      if (rows == 0) {
        throw Exception('Mục tiêu không tồn tại hoặc bạn không có quyền xóa.');
      }
    });
  }

  /// Thêm khoản tiền đóng góp vào mục tiêu (Transaction SQLite an toàn)
  Future<void> addContribution({
    required int goalId,
    required int userId,
    required int amount,
    required String date,
    String? note,
  }) async {
    if (amount <= 0) {
      throw Exception('Số tiền đóng góp phải lớn hơn 0.');
    }

    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      // 1. Kiểm tra quyền sở hữu goal
      final goalRes = await txn.query(
        'savings_goals',
        where: 'id = ? AND user_id = ?',
        whereArgs: [goalId, userId],
        limit: 1,
      );

      if (goalRes.isEmpty) {
        throw Exception('Mục tiêu tiết kiệm không tồn tại.');
      }

      final goal = SavingsGoalModel.fromMap(goalRes.first);

      // 2. Insert contribution
      final contribution = SavingsContributionModel(
        goalId: goalId,
        amount: amount,
        contributionDate: date,
        note: note,
      );
      await txn.insert('savings_contributions', contribution.toMap());

      // 3. Tính lại tổng đã tiết kiệm
      final sumRes = await txn.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) as total FROM savings_contributions WHERE goal_id = ?',
        [goalId],
      );
      final newSavedAmount = sumRes.first['total'] as int? ?? 0;

      // 4. Cập nhật saved_amount và tự động hoàn thành nếu đã đạt mục tiêu
      final newStatus = newSavedAmount >= goal.targetAmount
          ? AppConstants.goalCompleted
          : AppConstants.goalInProgress;

      await txn.update(
        'savings_goals',
        {
          'saved_amount': newSavedAmount,
          'status': newStatus,
        },
        where: 'id = ?',
        whereArgs: [goalId],
      );
    });
  }

  /// Lấy lịch sử các khoản đóng góp của 1 mục tiêu
  Future<List<SavingsContributionModel>> getContributions(int goalId) async {
    final db = await _dbHelper.database;
    final results = await db.query(
      'savings_contributions',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'contribution_date DESC, id DESC',
    );

    return results.map((m) => SavingsContributionModel.fromMap(m)).toList();
  }

  /// Xóa một khoản đóng góp và cập nhật lại tổng saved_amount
  Future<void> deleteContribution(int contributionId, int goalId, int userId) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      // Xác minh goal thuộc về user
      final goalRes = await txn.query(
        'savings_goals',
        where: 'id = ? AND user_id = ?',
        whereArgs: [goalId, userId],
        limit: 1,
      );
      if (goalRes.isEmpty) {
        throw Exception('Mục tiêu không tồn tại.');
      }
      final goal = SavingsGoalModel.fromMap(goalRes.first);

      // Xóa contribution
      await txn.delete('savings_contributions', where: 'id = ?', whereArgs: [contributionId]);

      // Tính lại tổng
      final sumRes = await txn.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) as total FROM savings_contributions WHERE goal_id = ?',
        [goalId],
      );
      final newSavedAmount = sumRes.first['total'] as int? ?? 0;
      final newStatus = newSavedAmount >= goal.targetAmount
          ? AppConstants.goalCompleted
          : AppConstants.goalInProgress;

      await txn.update(
        'savings_goals',
        {
          'saved_amount': newSavedAmount,
          'status': newStatus,
        },
        where: 'id = ?',
        whereArgs: [goalId],
      );
    });
  }
}
