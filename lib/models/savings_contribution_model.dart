class SavingsContributionModel {
  final int? id;
  final int goalId;
  final String userId;
  final int amount; // VNĐ (> 0)
  final String contributionDate; // ISO 8601
  final String? note;

  SavingsContributionModel({
    this.id,
    required this.goalId,
    required this.userId,
    required this.amount,
    required this.contributionDate,
    this.note,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'goal_id': goalId,
      'user_id': userId,
      'amount': amount,
      'contribution_date': contributionDate,
      'note': note,
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory SavingsContributionModel.fromMap(Map<String, dynamic> map) {
    return SavingsContributionModel(
      id: (map['id'] as num?)?.toInt(),
      goalId: (map['goal_id'] as num?)?.toInt() ?? 0,
      userId: map['user_id']?.toString() ?? '',
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      contributionDate: map['contribution_date']?.toString() ?? '',
      note: map['note'] as String?,
    );
  }
}
