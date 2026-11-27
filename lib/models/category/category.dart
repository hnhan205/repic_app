class Category {
  const Category({
    required this.id,
    required this.name,
    required this.colorValue,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final int colorValue;
  final bool isDefault;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color_value': colorValue,
      'is_default': isDefault ? 1 : 0,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    final rawIsDefault = map['is_default'];
    final isDefault = rawIsDefault is bool
        ? rawIsDefault
        : (rawIsDefault as int? ?? 0) == 1;

    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      colorValue: map['color_value'] as int,
      isDefault: isDefault,
    );
  }

  Category copyWith({
    String? id,
    String? name,
    int? colorValue,
    bool? isDefault,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Category &&
        other.id == id &&
        other.name == name &&
        other.colorValue == colorValue &&
        other.isDefault == isDefault;
  }

  @override
  int get hashCode => Object.hash(id, name, colorValue, isDefault);

  @override
  String toString() {
    return 'Category(id: $id, name: $name, colorValue: $colorValue, isDefault: $isDefault)';
  }
}
