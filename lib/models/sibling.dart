class Sibling {
  final String id;
  final String familyId;
  final String name;
  final DateTime? birthday;
  final int ageOrder; // 1 = eldest (earliest birthday)
  final int startingTotal;
  final bool isAway;
  final String? userAuthId;
  final DateTime createdAt;

  Sibling({
    required this.id,
    required this.familyId,
    required this.name,
    this.birthday,
    required this.ageOrder,
    required this.startingTotal,
    required this.isAway,
    this.userAuthId,
    required this.createdAt,
  });

  factory Sibling.fromJson(Map<String, dynamic> json) {
    return Sibling(
      id: json['id'] ?? '',
      familyId: json['family_id'] ?? '',
      name: json['name'] ?? '',
      birthday: json['birthday'] != null
          ? DateTime.tryParse(json['birthday'].toString())
          : null,
      ageOrder: json['age_order'] ?? 1,
      startingTotal: json['starting_total'] ?? 0,
      isAway: json['is_away'] ?? false,
      userAuthId: json['user_auth_id'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'family_id': familyId,
      'name': name,
      'birthday': birthday?.toIso8601String().split('T').first,
      'age_order': ageOrder,
      'starting_total': startingTotal,
      'is_away': isAway,
      'user_auth_id': userAuthId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Sibling copyWith({
    String? name,
    DateTime? birthday,
    int? ageOrder,
    int? startingTotal,
    bool? isAway,
  }) {
    return Sibling(
      id: id,
      familyId: familyId,
      name: name ?? this.name,
      birthday: birthday ?? this.birthday,
      ageOrder: ageOrder ?? this.ageOrder,
      startingTotal: startingTotal ?? this.startingTotal,
      isAway: isAway ?? this.isAway,
      userAuthId: userAuthId,
      createdAt: createdAt,
    );
  }
}
