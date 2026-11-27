import 'package:sqflite/sqflite.dart';

import '../../database/app_database.dart';
import '../../models/photo/photo.dart';

class PhotoRepository {
  PhotoRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<void> insertPhoto(Photo photo) async {
    final db = await _appDatabase.database;
    await db.insert(
      'photos',
      photo.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Photo>> getAllPhotos() async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'photos',
      orderBy: 'created_at DESC',
    );
    return maps.map(Photo.fromMap).toList();
  }

  Future<List<Photo>> getPhotosByCategory(String categoryId) async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'photos',
      where: 'category_id = ?',
      whereArgs: [categoryId],
      orderBy: 'created_at DESC',
    );
    return maps.map(Photo.fromMap).toList();
  }

  Future<List<Photo>> getUncategorizedPhotos() async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'photos',
      where: 'category_id IS NULL',
      orderBy: 'created_at DESC',
    );
    return maps.map(Photo.fromMap).toList();
  }

  Future<List<Photo>> getPhotosBySession(String sessionId) async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'photos',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'created_at DESC',
    );
    return maps.map(Photo.fromMap).toList();
  }

  Future<void> updatePhotoCategory(String photoId, String? categoryId) async {
    final db = await _appDatabase.database;
    await db.update(
      'photos',
      {'category_id': categoryId},
      where: 'id = ?',
      whereArgs: [photoId],
    );
  }

  Future<void> updatePhotoNote(String photoId, String? note) async {
    final db = await _appDatabase.database;
    final trimmed = note?.trim();
    await db.update(
      'photos',
      {'note': (trimmed == null || trimmed.isEmpty) ? null : trimmed},
      where: 'id = ?',
      whereArgs: [photoId],
    );
  }

  Future<void> assignCategoryToSessionPhotos(
    String sessionId,
    String categoryId,
  ) async {
    final db = await _appDatabase.database;
    await db.update(
      'photos',
      {'category_id': categoryId},
      where: 'session_id = ? AND category_id IS NULL',
      whereArgs: [sessionId],
    );
  }

  Future<void> deletePhoto(String photoId) async {
    final db = await _appDatabase.database;
    await db.delete(
      'photos',
      where: 'id = ?',
      whereArgs: [photoId],
    );
  }

  Future<void> deletePhotosBySession(String sessionId) async {
    final db = await _appDatabase.database;
    await db.delete(
      'photos',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
  }
}
