import 'package:flutter/foundation.dart' hide Category;

import 'package:repic_app/models/category/category.dart';
import 'package:repic_app/services/category/category_service.dart';

class CategoryProvider extends ChangeNotifier {
  final CategoryService _categoryService;

  CategoryProvider(this._categoryService);

  List<Category> _categories = const [];
  bool _isLoading = false;
  String? _error;

  List<Category> get categories => List.unmodifiable(_categories);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadCategories() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _categories = await _categoryService.getCategories();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Category?> addCategory({
    required String name,
    required int colorValue,
  }) async {
    _error = null;
    try {
      final created = await _categoryService.createCategory(
        name: name,
        colorValue: colorValue,
      );
      _categories = await _categoryService.getCategories();
      notifyListeners();
      return created;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Category? categoryById(String? id) {
    if (id == null) return null;
    for (final category in _categories) {
      if (category.id == id) {
        return category;
      }
    }
    return null;
  }
}
