import '../core/constants/app_constants.dart';

class SavingsGoalModel {
  final int? id;
  final String userId;
  final String name;
  final int targetAmount; // VNĐ
  final int savedAmount; // VNĐ (tự động đồng bộ qua trigger PostgreSQL)
  final String startDate; // yyyy-MM-dd
  final String deadline; // yyyy-MM-dd
  final String status; // 'in_progress' | 'completed'

  SavingsGoalModel({
    this.id,
    required this.userId,
    required this.name,
    required this.targetAmount,
    this.savedAmount = 0,
    required this.startDate,
    required this.deadline,
    this.status = AppConstants.goalInProgress,
  });

  int get remainingAmount => (targetAmount - savedAmount).clamp(0, targetAmount);
  double get progressPercent => targetAmount > 0 ? (savedAmount / targetAmount).clamp(0.0, 1.0) : 0.0;
  int get progressPercentInt => (progressPercent * 100).round();
  bool get isCompleted => status == AppConstants.goalCompleted || savedAmount >= targetAmount;

  int get daysRemaining {
    try {
      final deadlineDate = DateTime.parse(deadline);
      final now = DateTime.now();
      final diff = deadlineDate.difference(DateTime(now.year, now.month, now.day)).inDays;
      return diff < 0 ? 0 : diff;
    } catch (_) {
      return 0;
    }
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'user_id': userId,
      'name': name,
      'target_amount': targetAmount,
      'saved_amount': savedAmount,
      'start_date': startDate,
      'deadline': deadline,
      'status': status,
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory SavingsGoalModel.fromMap(Map<String, dynamic> map) {
    return SavingsGoalModel(
      id: (map['id'] as num?)?.toInt(),
      userId: map['user_id']?.toString() ?? '',
      name: map['name'] as String? ?? '',
      targetAmount: (map['target_amount'] as num?)?.toInt() ?? 0,
      savedAmount: (map['saved_amount'] as num?)?.toInt() ?? 0,
      startDate: map['start_date']?.toString() ?? '',
      deadline: map['deadline']?.toString() ?? '',
      status: map['status'] as String? ?? AppConstants.goalInProgress,
    );
  }

  SavingsGoalModel copyWith({
    int? id,
    String? userId,
    String? name,
    int? targetAmount,
    int? savedAmount,
    String? startDate,
    String? deadline,
    String? status,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      startDate: startDate ?? this.startDate,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
    );
  }
}
