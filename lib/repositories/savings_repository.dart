import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/savings_contribution_model.dart';
import '../models/savings_goal_model.dart';

class SavingsRepository {
  SupabaseClient get _client => Supabase.instance.client;

  /// Lấy danh sách mục tiêu tiết kiệm
  Future<List<SavingsGoalModel>> getGoals(String userId, {String? status}) async {
    var query = _client
        .from('savings_goals')
        .select()
        .eq('user_id', userId);

    if (status != null) {
      query = query.eq('status', status);
    }

    final List<dynamic> rows = await query.order('deadline', ascending: true);
    final goals = rows
        .map((m) => SavingsGoalModel.fromMap(Map<String, dynamic>.from(m)))
        .toList();

    // Đưa mục tiêu đang thực hiện lên trước mục tiêu đã hoàn thành
    goals.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return a.deadline.compareTo(b.deadline);
    });

    return goals;
  }

  /// Lấy chi tiết một mục tiêu
  Future<SavingsGoalModel?> getGoalById(int goalId, String userId) async {
    final data = await _client
        .from('savings_goals')
        .select()
        .eq('id', goalId)
        .eq('user_id', userId)
        .maybeSingle();

    if (data == null) return null;
    return SavingsGoalModel.fromMap(data);
  }

  /// Tạo mục tiêu tiết kiệm mới
  Future<SavingsGoalModel> addGoal(SavingsGoalModel goal) async {
    if (goal.targetAmount <= 0) {
      throw Exception('Số tiền mục tiêu phải lớn hơn 0.');
    }
    if (goal.name.trim().isEmpty) {
      throw Exception('Tên mục tiêu không được để trống.');
    }

    final inserted = await _client
        .from('savings_goals')
        .insert({
          'user_id': goal.userId,
          'name': goal.name.trim(),
          'target_amount': goal.targetAmount,
          'saved_amount': goal.savedAmount,
          'start_date': goal.startDate,
          'deadline': goal.deadline,
          'status': goal.status,
        })
        .select()
        .single();

    return SavingsGoalModel.fromMap(inserted);
  }

  /// Cập nhật thông tin mục tiêu
  Future<void> updateGoal(SavingsGoalModel goal) async {
    if (goal.id == null) {
      throw Exception('Không tìm thấy mục tiêu.');
    }
    if (goal.targetAmount <= 0) {
      throw Exception('Số tiền mục tiêu phải lớn hơn 0.');
    }

    await _client
        .from('savings_goals')
        .update({
          'name': goal.name.trim(),
          'target_amount': goal.targetAmount,
          'deadline': goal.deadline,
        })
        .eq('id', goal.id!)
        .eq('user_id', goal.userId);
  }

  /// Xóa mục tiêu tiết kiệm (cascade xóa contributions theo FK trên PostgreSQL)
  Future<void> deleteGoal(int goalId, String userId) async {
    await _client
        .from('savings_goals')
        .delete()
        .eq('id', goalId)
        .eq('user_id', userId);
  }

  /// Thêm khoản tiền đóng góp vào mục tiêu
  /// Trigger PostgreSQL tự động tính lại saved_amount và cập nhật status!
  Future<void> addContribution({
    required int goalId,
    required String userId,
    required int amount,
    required String date,
    String? note,
  }) async {
    if (amount <= 0) {
      throw Exception('Số tiền đóng góp phải lớn hơn 0.');
    }

    await _client.from('savings_contributions').insert({
      'goal_id': goalId,
      'user_id': userId,
      'amount': amount,
      'contribution_date': date,
      'note': note,
    });
  }

  /// Lấy lịch sử các khoản đóng góp của 1 mục tiêu
  Future<List<SavingsContributionModel>> getContributions(int goalId) async {
    final List<dynamic> rows = await _client
        .from('savings_contributions')
        .select()
        .eq('goal_id', goalId)
        .order('contribution_date', ascending: false);

    return rows
        .map((m) => SavingsContributionModel.fromMap(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// Xóa một khoản đóng góp (Trigger PostgreSQL tự cập nhật lại saved_amount)
  Future<void> deleteContribution(
    int contributionId,
    int goalId,
    String userId,
  ) async {
    await _client
        .from('savings_contributions')
        .delete()
        .eq('id', contributionId)
        .eq('user_id', userId);
  }
}
