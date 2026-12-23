class Sibling {
  final String id;
  final String familyId;
  final String name;
  final int ageOrder; // 1 = eldest, 2 = second eldest, etc.
  final int startingTotal;
  final bool isAway;
  final String? userAuthId;
  final DateTime createdAt;

  Sibling({
    required this.id,
    required this.familyId,
    required this.name,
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
      'family_id': familyId,
      'name': name,
      'age_order': ageOrder,
      'starting_total': startingTotal,
      'is_away': isAway,
      'user_auth_id': userAuthId,
    };
  }

  Sibling copyWith({
    String? name,
    int? ageOrder,
    int? startingTotal,
    bool? isAway,
  }) {
    return Sibling(
      id: id,
      familyId: familyId,
      name: name ?? this.name,
      ageOrder: ageOrder ?? this.ageOrder,
      startingTotal: startingTotal ?? this.startingTotal,
      isAway: isAway ?? this.isAway,
      userAuthId: userAuthId,
      createdAt: createdAt,
    );
  }
}
