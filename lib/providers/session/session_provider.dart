import 'package:flutter/foundation.dart';

import 'package:repic_app/models/session/session.dart';
import 'package:repic_app/services/photo/photo_service.dart';
import 'package:repic_app/services/session/session_service.dart';

class SessionProvider extends ChangeNotifier {
  final SessionService _sessionService;
  final PhotoService _photoService;

  SessionProvider(this._sessionService, this._photoService);

  Session? _currentSession;
  int _sessionPhotoCount = 0;
  bool _isLoading = false;
  String? _error;

  Session? get currentSession => _currentSession;
  int get sessionPhotoCount => _sessionPhotoCount;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<Session?> checkActiveSession() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final session = await _sessionService.getActiveSession();
      _currentSession = session;
      if (session != null) {
        final photos = await _photoService.getSessionPhotos(session.id);
        _sessionPhotoCount = photos.length;
      } else {
        _sessionPhotoCount = 0;
      }
      return _currentSession;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Session?> startNewSession({String? activeCategoryId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final session = await _sessionService.startSession(
        activeCategoryId: activeCategoryId,
      );
      _currentSession = session;
      _sessionPhotoCount = 0;
      return session;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setActiveCategory(String? categoryId) async {
    final session = _currentSession;
    if (session == null) return;

    _error = null;
    try {
      _currentSession = await _sessionService.updateActiveCategory(
        session,
        categoryId,
      );
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void incrementPhotoCount() {
    _sessionPhotoCount++;
    notifyListeners();
  }

  Future<void> endCurrentSession({String? batchCategoryId}) async {
    final session = _currentSession;
    if (session == null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _sessionService.endSession(
        session,
        batchCategoryId: batchCategoryId,
      );
      _currentSession = null;
      _sessionPhotoCount = 0;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> discardCurrentSession() async {
    final session = _currentSession;
    if (session == null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _sessionService.discardSession(session);
      _currentSession = null;
      _sessionPhotoCount = 0;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
