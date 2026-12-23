class Wash {
  final String id;
  final String familyId;
  final String washerId;
  final String? coveredForId;
  final DateTime loggedAt;
  final String status; // 'pending', 'confirmed', 'rejected'
  final String? confirmedById;
  final DateTime? confirmedAt;
  final DateTime createdAt;

  Wash({
    required this.id,
    required this.familyId,
    required this.washerId,
    this.coveredForId,
    required this.loggedAt,
    required this.status,
    this.confirmedById,
    this.confirmedAt,
    required this.createdAt,
  });

  factory Wash.fromJson(Map<String, dynamic> json) {
    return Wash(
      id: json['id'] ?? '',
      familyId: json['family_id'] ?? '',
      washerId: json['washer_id'] ?? '',
      coveredForId: json['covered_for_id'],
      loggedAt: json['logged_at'] != null
          ? DateTime.parse(json['logged_at'])
          : DateTime.now(),
      status: json['status'] ?? 'pending',
      confirmedById: json['confirmed_by_id'],
      confirmedAt: json['confirmed_at'] != null
          ? DateTime.parse(json['confirmed_at'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'family_id': familyId,
      'washer_id': washerId,
      'covered_for_id': coveredForId,
      'logged_at': loggedAt.toIso8601String(),
      'status': status,
      'confirmed_by_id': confirmedById,
      'confirmed_at': confirmedAt?.toIso8601String(),
    };
  }
}
