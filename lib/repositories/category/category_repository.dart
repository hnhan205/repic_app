import 'package:sqflite/sqflite.dart';

import '../../database/app_database.dart';
import '../../models/category/category.dart';

class CategoryRepository {
  CategoryRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<Category>> getAllCategories() async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'categories',
      orderBy: 'is_default DESC, name ASC',
    );
    return maps.map(Category.fromMap).toList();
  }

  Future<Category?> getCategoryById(String id) async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) {
      return null;
    }
    return Category.fromMap(maps.first);
  }

  Future<void> insertCategory(Category category) async {
    final db = await _appDatabase.database;
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
