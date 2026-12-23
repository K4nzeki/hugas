class HistoryLog {
  final String id;
  final String familyId;
  final String? washId;
  final String actionType;
  final String actorId;
  final String? approverId;
  final Map<String, dynamic> details;
  final DateTime createdAt;

  HistoryLog({
    required this.id,
    required this.familyId,
    this.washId,
    required this.actionType,
    required this.actorId,
    this.approverId,
    required this.details,
    required this.createdAt,
  });

  factory HistoryLog.fromJson(Map<String, dynamic> json) {
    return HistoryLog(
      id: json['id'] ?? '',
      familyId: json['family_id'] ?? '',
      washId: json['wash_id'],
      actionType: json['action_type'] ?? '',
      actorId: json['actor_id'] ?? '',
      approverId: json['approver_id'],
      details: json['details'] is Map<String, dynamic>
          ? json['details']
          : {},
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'family_id': familyId,
      'wash_id': washId,
      'action_type': actionType,
      'actor_id': actorId,
      'approver_id': approverId,
      'details': details,
    };
  }
}
