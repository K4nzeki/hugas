class Swap {
  final String id;
  final String familyId;
  final String requesterId;
  final String targetSiblingId;
  final String status; // 'pending', 'accepted', 'rejected'
  final DateTime createdAt;

  Swap({
    required this.id,
    required this.familyId,
    required this.requesterId,
    required this.targetSiblingId,
    required this.status,
    required this.createdAt,
  });

  factory Swap.fromJson(Map<String, dynamic> json) {
    return Swap(
      id: json['id'] ?? '',
      familyId: json['family_id'] ?? '',
      requesterId: json['requester_id'] ?? '',
      targetSiblingId: json['target_sibling_id'] ?? '',
      status: json['status'] ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'family_id': familyId,
      'requester_id': requesterId,
      'target_sibling_id': targetSiblingId,
      'status': status,
    };
  }
}
