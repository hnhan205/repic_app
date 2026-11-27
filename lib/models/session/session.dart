enum SessionStatus { active, closed }

class Session {
  const Session({
    required this.id,
    this.activeCategoryId,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String? activeCategoryId;
  final SessionStatus status;
  final DateTime createdAt;

  bool get isBatchMode => activeCategoryId == null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'active_category_id': activeCategoryId,
      'status': status.name,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Session.fromMap(Map<String, dynamic> map) {
    final rawCreatedAt = map['created_at'];
    final createdAt = rawCreatedAt is int
        ? DateTime.fromMillisecondsSinceEpoch(rawCreatedAt)
        : DateTime.parse(rawCreatedAt as String);

    return Session(
      id: map['id'] as String,
      activeCategoryId: map['active_category_id'] as String?,
      status: SessionStatus.values.byName(map['status'] as String),
      createdAt: createdAt,
    );
  }

  Session copyWith({
    String? id,
    String? activeCategoryId,
    bool clearActiveCategoryId = false,
    SessionStatus? status,
    DateTime? createdAt,
  }) {
    return Session(
      id: id ?? this.id,
      activeCategoryId: clearActiveCategoryId
          ? null
          : (activeCategoryId ?? this.activeCategoryId),
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Session &&
        other.id == id &&
        other.activeCategoryId == activeCategoryId &&
        other.status == status &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(id, activeCategoryId, status, createdAt);

  @override
  String toString() {
    return 'Session(id: $id, activeCategoryId: $activeCategoryId, status: $status, createdAt: $createdAt)';
  }
}
