import 'package:repic_app/models/category/category.dart';
import 'package:repic_app/repositories/category/category_repository.dart';

class CategoryService {
  final CategoryRepository _categoryRepository;

  CategoryService(this._categoryRepository);

  Future<List<Category>> getCategories() {
    return _categoryRepository.getAllCategories();
  }

  Future<Category?> getCategoryById(String id) {
    return _categoryRepository.getCategoryById(id);
  }
}
