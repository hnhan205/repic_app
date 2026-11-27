import 'package:flutter/foundation.dart';

import 'package:repic_app/models/photo/photo.dart';
import 'package:repic_app/models/session/session.dart';
import 'package:repic_app/services/photo/photo_service.dart';

class PhotoProvider extends ChangeNotifier {
  final PhotoService _photoService;

  PhotoProvider(this._photoService);

  List<Photo> _photos = const [];
  String? _selectedCategoryId;
  bool _uncategorizedOnly = false;
  bool _isLoading = false;
  String? _error;

  List<Photo> get photos => List.unmodifiable(_photos);
  String? get selectedCategoryId => _selectedCategoryId;
  bool get uncategorizedOnly => _uncategorizedOnly;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadPhotos() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _photos = await _photoService.getPhotos(
        categoryId: _selectedCategoryId,
        uncategorizedOnly: _uncategorizedOnly,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> filterByCategory(
    String? categoryId, {
    bool uncategorizedOnly = false,
  }) async {
    _selectedCategoryId = uncategorizedOnly ? null : categoryId;
    _uncategorizedOnly = uncategorizedOnly;
    await loadPhotos();
  }

  Future<Photo?> saveCapturedPhoto(
    String tempPath,
    Session session, {
    String? note,
  }) async {
    _error = null;
    try {
      final photo = await _photoService.captureAndSavePhoto(
        tempImagePath: tempPath,
        session: session,
        note: note,
      );
      await loadPhotos();
      return photo;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> updatePhotoCategory(String photoId, String? categoryId) async {
    _error = null;
    try {
      await _photoService.changePhotoCategory(photoId, categoryId);
      await loadPhotos();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> updatePhotoNote(String photoId, String? note) async {
    _error = null;
    try {
      await _photoService.updatePhotoNote(photoId, note);
      await loadPhotos();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deletePhoto(Photo photo) async {
    _error = null;
    try {
      await _photoService.deletePhoto(photo);
      await loadPhotos();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deletePhotos(List<Photo> photosToDelete) async {
    if (photosToDelete.isEmpty) return;
    _error = null;
    try {
      await _photoService.deletePhotos(photosToDelete);
      await loadPhotos();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
}
