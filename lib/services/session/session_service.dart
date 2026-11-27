import 'package:uuid/uuid.dart';

import 'package:repic_app/models/session/session.dart';
import 'package:repic_app/repositories/photo/photo_repository.dart';
import 'package:repic_app/repositories/session/session_repository.dart';
import 'package:repic_app/services/storage/storage_service.dart';

class SessionService {
  final SessionRepository _sessionRepository;
  final PhotoRepository _photoRepository;
  final StorageService _storageService;
  final Uuid _uuid;

  SessionService(
    this._sessionRepository,
    this._photoRepository,
    this._storageService, {
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  Future<Session> startSession({String? activeCategoryId}) async {
    final session = Session(
      id: _uuid.v4(),
      activeCategoryId: activeCategoryId,
      status: SessionStatus.active,
      createdAt: DateTime.now(),
    );
    await _sessionRepository.createSession(session);
    return session;
  }

  Future<Session?> getActiveSession() {
    return _sessionRepository.getActiveSession();
  }

  Future<Session> updateActiveCategory(
    Session session,
    String? categoryId,
  ) async {
    final updated = Session(
      id: session.id,
      activeCategoryId: categoryId,
      status: session.status,
      createdAt: session.createdAt,
    );
    await _sessionRepository.updateSession(updated);
    return updated;
  }

  Future<Session> endSession(
    Session session, {
    String? batchCategoryId,
  }) async {
    if (batchCategoryId != null) {
      await _photoRepository.assignCategoryToSessionPhotos(
        session.id,
        batchCategoryId,
      );
    }

    final closed = Session(
      id: session.id,
      activeCategoryId: session.activeCategoryId,
      status: SessionStatus.closed,
      createdAt: session.createdAt,
    );
    await _sessionRepository.updateSession(closed);
    return closed;
  }

  Future<void> discardSession(Session session) async {
    final photos = await _photoRepository.getPhotosBySession(session.id);
    for (final photo in photos) {
      await _storageService.deleteImage(photo.imagePath);
    }
    await _photoRepository.deletePhotosBySession(session.id);
    await _sessionRepository.deleteSession(session.id);
  }
}
