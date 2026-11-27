import 'package:sqflite/sqflite.dart';

import '../../database/app_database.dart';
import '../../models/session/session.dart';

class SessionRepository {
  SessionRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<void> createSession(Session session) async {
    final db = await _appDatabase.database;
    await db.insert(
      'sessions',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Session?> getActiveSession() async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'sessions',
      where: 'status = ?',
      whereArgs: [SessionStatus.active.name],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (maps.isEmpty) {
      return null;
    }
    return Session.fromMap(maps.first);
  }

  Future<Session?> getSessionById(String id) async {
    final db = await _appDatabase.database;
    final maps = await db.query(
      'sessions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) {
      return null;
    }
    return Session.fromMap(maps.first);
  }

  Future<void> updateSession(Session session) async {
    final db = await _appDatabase.database;
    await db.update(
      'sessions',
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  Future<void> deleteSession(String id) async {
    final db = await _appDatabase.database;
    await db.delete(
      'sessions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
