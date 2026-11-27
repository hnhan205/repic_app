import 'package:camera/camera.dart';

class CameraService {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _selectedCameraIndex = 0;
  String? _errorMessage;

  CameraController? get controller => _controller;
  List<CameraDescription> get cameras => _cameras;
  bool get isInitialized =>
      _controller != null && _controller!.value.isInitialized;
  String? get errorMessage => _errorMessage;
  bool get canSwitchCamera => _cameras.length > 1;
  CameraLensDirection get currentLensDirection =>
      _controller?.description.lensDirection ??
      (_cameras.isNotEmpty
          ? _cameras[_selectedCameraIndex].lensDirection
          : CameraLensDirection.back);

  Future<void> initialize({
    CameraLensDirection preferredDirection = CameraLensDirection.back,
  }) async {
    _errorMessage = null;
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        _errorMessage = 'Không tìm thấy camera trên thiết bị.';
        return;
      }

      final preferredIndex = _cameras.indexWhere(
        (camera) => camera.lensDirection == preferredDirection,
      );
      _selectedCameraIndex = preferredIndex >= 0 ? preferredIndex : 0;

      await _initializeSelectedCamera();
    } on CameraException catch (e) {
      await _controller?.dispose();
      _controller = null;
      if (e.code == 'CameraAccessDenied' ||
          e.code == 'CameraAccessDeniedWithoutPrompt' ||
          e.code == 'CameraAccessRestricted') {
        _errorMessage = 'Ứng dụng chưa được cấp quyền truy cập camera.';
      } else {
        _errorMessage = e.description ?? 'Không thể khởi tạo camera (${e.code}).';
      }
    } catch (e) {
      await _controller?.dispose();
      _controller = null;
      _errorMessage = 'Không thể khởi tạo camera: $e';
    }
  }

  Future<void> switchCamera() async {
    if (_cameras.length <= 1) return;
    _errorMessage = null;

    final currentDirection = currentLensDirection;
    final targetDirection = currentDirection == CameraLensDirection.back
        ? CameraLensDirection.front
        : CameraLensDirection.back;

    final targetIndex = _cameras.indexWhere(
      (camera) => camera.lensDirection == targetDirection,
    );
    _selectedCameraIndex = targetIndex >= 0
        ? targetIndex
        : (_selectedCameraIndex + 1) % _cameras.length;

    try {
      await _initializeSelectedCamera();
    } on CameraException catch (e) {
      await _controller?.dispose();
      _controller = null;
      _errorMessage = e.description ?? 'Không thể đổi camera (${e.code}).';
    } catch (e) {
      await _controller?.dispose();
      _controller = null;
      _errorMessage = 'Không thể đổi camera: $e';
    }
  }

  Future<void> _initializeSelectedCamera() async {
    final selectedCamera = _cameras[_selectedCameraIndex];
    await _controller?.dispose();
    _controller = CameraController(
      selectedCamera,
      ResolutionPreset.high,
      enableAudio: false,
    );
    await _controller!.initialize();
  }

  Future<String> takePicture() async {
    final activeController = _controller;
    if (activeController == null || !activeController.value.isInitialized) {
      throw StateError('Camera chưa được khởi tạo.');
    }
    final XFile file = await activeController.takePicture();
    return file.path;
  }

  Future<void> dispose() async {
    await _controller?.dispose();
    _controller = null;
  }
}
