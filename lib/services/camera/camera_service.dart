import 'package:camera/camera.dart';

class CameraService {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  String? _errorMessage;

  CameraController? get controller => _controller;
  List<CameraDescription> get cameras => _cameras;
  bool get isInitialized =>
      _controller != null && _controller!.value.isInitialized;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    _errorMessage = null;
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        _errorMessage = 'Không tìm thấy camera trên thiết bị.';
        return;
      }

      final backCamera = _cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );

      await _controller?.dispose();
      _controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _controller!.initialize();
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
