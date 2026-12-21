class SavingsContributionModel {
  final int? id;
  final int goalId;
  final int amount; // INTEGER VNĐ (> 0)
  final String contributionDate; // yyyy-MM-dd HH:mm:ss
  final String? note;

  SavingsContributionModel({
    this.id,
    required this.goalId,
    required this.amount,
    required this.contributionDate,
    this.note,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'goal_id': goalId,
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
      id: map['id'] as int?,
      goalId: map['goal_id'] as int,
      amount: map['amount'] as int? ?? 0,
      contributionDate: map['contribution_date'] as String? ?? '',
      note: map['note'] as String?,
    );
  }
}

