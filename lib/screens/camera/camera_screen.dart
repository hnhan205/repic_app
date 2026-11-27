import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/providers/category/category_provider.dart';
import 'package:repic_app/providers/photo/photo_provider.dart';
import 'package:repic_app/providers/session/session_provider.dart';
import 'package:repic_app/screens/session/batch_assign_sheet.dart';
import 'package:repic_app/services/camera/camera_service.dart';
import 'package:repic_app/widgets/camera/capture_button.dart';
import 'package:repic_app/widgets/category/category_dropdown.dart';
import 'package:repic_app/widgets/session/session_banner.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final CameraService _cameraService = CameraService();

  bool _isInitializingCamera = true;
  bool _isCapturing = false;
  bool _isEnding = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initSessionAndCamera();
    });
  }

  Future<void> _initSessionAndCamera() async {
    final sessionProvider = context.read<SessionProvider>();
    if (sessionProvider.currentSession == null) {
      await sessionProvider.startNewSession();
    }
    await _initCamera();
  }

  Future<void> _initCamera() async {
    if (!mounted) return;
    setState(() {
      _isInitializingCamera = true;
      _cameraError = null;
    });

    try {
      await _cameraService.initialize();
      if (!mounted) return;
      if (!_cameraService.isInitialized) {
        setState(() {
          _cameraError =
              _cameraService.errorMessage ??
              'Không tìm thấy camera khả dụng trên thiết bị này.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraError = 'Không thể khởi tạo camera. Vui lòng kiểm tra quyền truy cập.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isInitializingCamera = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _cameraService.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    if (_isCapturing || !_cameraService.isInitialized) return;
    final sessionProvider = context.read<SessionProvider>();
    final photoProvider = context.read<PhotoProvider>();
    final session = sessionProvider.currentSession;
    if (session == null) return;

    setState(() => _isCapturing = true);
    try {
      final tempPath = await _cameraService.takePicture();
      await photoProvider.saveCapturedPhoto(tempPath, session);
      if (photoProvider.error != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi lưu ảnh: ${photoProvider.error}')),
        );
      } else {
        sessionProvider.incrementPhotoCount();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể chụp ảnh. Vui lòng thử lại.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  Future<void> _endSession() async {
    if (_isEnding) return;
    final sessionProvider = context.read<SessionProvider>();
    final photoProvider = context.read<PhotoProvider>();
    final session = sessionProvider.currentSession;

    if (session == null) {
      Navigator.of(context).pop();
      return;
    }

    String? batchCategoryId;
    if (session.isBatchMode && sessionProvider.sessionPhotoCount > 0) {
      final result = await BatchAssignSheet.show(
        context,
        photoCount: sessionProvider.sessionPhotoCount,
      );
      if (result == null || !result.confirmed) {
        return;
      }
      batchCategoryId = result.categoryId;
    }

    if (!mounted) return;
    setState(() => _isEnding = true);
    await sessionProvider.endCurrentSession(batchCategoryId: batchCategoryId);
    await photoProvider.loadPhotos();

    if (!mounted) return;
    setState(() => _isEnding = false);
    Navigator.of(context).pop();
  }

  Future<void> _handleBack() async {
    if (_isEnding) return;
    final sessionProvider = context.read<SessionProvider>();
    final session = sessionProvider.currentSession;

    if (session == null) {
      Navigator.of(context).pop();
      return;
    }

    if (sessionProvider.sessionPhotoCount > 0) {
      await _endSession();
      return;
    }

    setState(() => _isEnding = true);
    await sessionProvider.discardCurrentSession();
    if (!mounted) return;
    setState(() => _isEnding = false);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final sessionProvider = context.watch<SessionProvider>();
    final session = sessionProvider.currentSession;
    final activeCategory = session != null
        ? categoryProvider.categoryById(session.activeCategoryId)
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: _buildCameraPreview(),
              ),
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: _isEnding ? null : _handleBack,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.arrow_back),
                        tooltip: 'Quay lại thư viện',
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: CategoryDropdown(
                          categories: categoryProvider.categories,
                          selectedCategoryId: session?.activeCategoryId,
                          enabled: session != null && !_isEnding,
                          onChanged: (newCategoryId) {
                            sessionProvider.setActiveCategory(newCategoryId);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _isEnding ? null : _endSession,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black87,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        child: _isEnding
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text(
                                'Kết thúc',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                      ),
                    ],
                  ),
                  if (session != null) ...[
                    const SizedBox(height: 10),
                    SessionBanner(
                      session: session,
                      category: activeCategory,
                      photoCount: sessionProvider.sessionPhotoCount,
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: Center(
                child: CaptureButton(
                  onPressed: _capturePhoto,
                  isCapturing: _isCapturing,
                  enabled: _cameraService.isInitialized &&
                      !_isInitializingCamera &&
                      !_isEnding,
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (_isInitializingCamera) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 12),
            Text(
              'Đang mở camera...',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    if (_cameraError != null ||
        !_cameraService.isInitialized ||
        _cameraService.controller == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Colors.white54,
                size: 64,
              ),
              const SizedBox(height: 16),
              const Text(
                'Không thể truy cập camera',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _cameraError ??
                    'Thiết bị không có camera hoặc chưa được cấp quyền.',
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _initCamera,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: CameraPreview(_cameraService.controller!),
    );
  }
}
