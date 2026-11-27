import 'package:uuid/uuid.dart';

import 'package:repic_app/models/photo/photo.dart';
import 'package:repic_app/models/session/session.dart';
import 'package:repic_app/repositories/photo/photo_repository.dart';
import 'package:repic_app/services/storage/storage_service.dart';

class PhotoService {
  final PhotoRepository _photoRepository;
  final StorageService _storageService;
  final Uuid _uuid;

  PhotoService(
    this._photoRepository,
    this._storageService, {
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  Future<Photo> captureAndSavePhoto({
    required String tempImagePath,
    required Session session,
    String? note,
  }) async {
    final savedPath = await _storageService.saveImage(tempImagePath);
    final trimmedNote = note?.trim();
    final photo = Photo(
      id: _uuid.v4(),
      imagePath: savedPath,
      categoryId: session.activeCategoryId,
      sessionId: session.id,
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      createdAt: DateTime.now(),
    );
    await _photoRepository.insertPhoto(photo);
    return photo;
  }

  Future<List<Photo>> getPhotos({
    String? categoryId,
    bool uncategorizedOnly = false,
  }) {
    if (uncategorizedOnly) {
      return _photoRepository.getUncategorizedPhotos();
    }
    if (categoryId != null) {
      return _photoRepository.getPhotosByCategory(categoryId);
    }
    return _photoRepository.getAllPhotos();
  }

  Future<List<Photo>> getSessionPhotos(String sessionId) {
    return _photoRepository.getPhotosBySession(sessionId);
  }

  Future<void> changePhotoCategory(String photoId, String? categoryId) {
    return _photoRepository.updatePhotoCategory(photoId, categoryId);
  }

  Future<void> updatePhotoNote(String photoId, String? note) {
    return _photoRepository.updatePhotoNote(photoId, note);
  }

  Future<void> deletePhoto(Photo photo) async {
    await _storageService.deleteImage(photo.imagePath);
    await _photoRepository.deletePhoto(photo.id);
  }

  Future<void> deletePhotos(List<Photo> photos) async {
    for (final photo in photos) {
      await _storageService.deleteImage(photo.imagePath);
      await _photoRepository.deletePhoto(photo.id);
    }
  }
}
