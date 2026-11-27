import '../models/category/category.dart';

class AppConstants {
  AppConstants._();

  static const String dbName = 'repic.db';
  static const int dbVersion = 2;
  static const int gridColumns = 3;
  static const String photosFolderName = 'repic_photos';

  static const List<Category> defaultCategories = [
    Category(
      id: 'cat_study',
      name: 'Học tập',
      colorValue: 0xFF2563EB,
      isDefault: true,
    ),
    Category(
      id: 'cat_work',
      name: 'Công việc',
      colorValue: 0xFFD97706,
      isDefault: true,
    ),
    Category(
      id: 'cat_personal',
      name: 'Cá nhân',
      colorValue: 0xFF16A34A,
      isDefault: true,
    ),
    Category(
      id: 'cat_other',
      name: 'Khác',
      colorValue: 0xFF9333EA,
      isDefault: true,
    ),
  ];
}
