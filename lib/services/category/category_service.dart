import 'package:repic_app/models/category/category.dart';
import 'package:repic_app/repositories/category/category_repository.dart';
import 'package:uuid/uuid.dart';

class CategoryService {
  final CategoryRepository _categoryRepository;
  final Uuid _uuid;

  CategoryService(this._categoryRepository, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  Future<List<Category>> getCategories() {
    return _categoryRepository.getAllCategories();
  }

  Future<Category?> getCategoryById(String id) {
    return _categoryRepository.getCategoryById(id);
  }

  Future<Category> createCategory({
    required String name,
    required int colorValue,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Tên nhãn không được để trống');
    }
    final category = Category(
      id: 'cat_${_uuid.v4()}',
      name: trimmed,
      colorValue: colorValue,
      isDefault: false,
    );
    await _categoryRepository.insertCategory(category);
    return category;
  }
}
