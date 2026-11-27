class Photo {
  const Photo({
    required this.id,
    required this.imagePath,
    this.categoryId,
    required this.sessionId,
    this.note,
    required this.createdAt,
  });

  final String id;
  final String imagePath;
  final String? categoryId;
  final String sessionId;
  final String? note;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'image_path': imagePath,
      'category_id': categoryId,
      'session_id': sessionId,
      'note': note,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Photo.fromMap(Map<String, dynamic> map) {
    final rawCreatedAt = map['created_at'];
    final createdAt = rawCreatedAt is int
        ? DateTime.fromMillisecondsSinceEpoch(rawCreatedAt)
        : DateTime.parse(rawCreatedAt as String);

    return Photo(
      id: map['id'] as String,
      imagePath: map['image_path'] as String,
      categoryId: map['category_id'] as String?,
      sessionId: map['session_id'] as String,
      note: map['note'] as String?,
      createdAt: createdAt,
    );
  }

  Photo copyWith({
    String? id,
    String? imagePath,
    String? categoryId,
    bool clearCategoryId = false,
    String? sessionId,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
  }) {
    return Photo(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      sessionId: sessionId ?? this.sessionId,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Photo &&
        other.id == id &&
        other.imagePath == imagePath &&
        other.categoryId == categoryId &&
        other.sessionId == sessionId &&
        other.note == note &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, imagePath, categoryId, sessionId, note, createdAt);

  @override
  String toString() {
    return 'Photo(id: $id, imagePath: $imagePath, categoryId: $categoryId, sessionId: $sessionId, note: $note, createdAt: $createdAt)';
  }
}
