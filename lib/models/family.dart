class Family {
  final String id;
  final String familyCode;
  final String reminderTime;
  final DateTime createdAt;

  Family({
    required this.id,
    required this.familyCode,
    required this.reminderTime,
    required this.createdAt,
  });

  factory Family.fromJson(Map<String, dynamic> json) {
    return Family(
      id: json['id'] ?? '',
      familyCode: json['family_code'] ?? '',
      reminderTime: json['reminder_time'] ?? '20:00:00',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'family_code': familyCode,
      'reminder_time': reminderTime,
    };
  }
}
