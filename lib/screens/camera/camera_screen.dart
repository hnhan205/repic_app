import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/app/routes/app_routes.dart';
import 'package:repic_app/models/session/session.dart';
import 'package:repic_app/providers/category/category_provider.dart';
import 'package:repic_app/providers/photo/photo_provider.dart';
import 'package:repic_app/providers/session/session_provider.dart';
import 'package:repic_app/providers/theme/theme_provider.dart';
import 'package:repic_app/screens/session/batch_assign_sheet.dart';
import 'package:repic_app/screens/session/session_recovery_dialog.dart';
import 'package:repic_app/services/camera/camera_service.dart';
import 'package:repic_app/widgets/camera/capture_button.dart';
import 'package:repic_app/widgets/category/add_category_dialog.dart';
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
  bool _hasCheckedStartupRecovery = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeStartup();
    });
  }

  Future<void> _initializeStartup() async {
    final categoryProvider = context.read<CategoryProvider>();
    final sessionProvider = context.read<SessionProvider>();

    await Future.wait([
      categoryProvider.loadCategories(),
      sessionProvider.checkActiveSession(),
    ]);

    if (!mounted) return;

    final activeSession = sessionProvider.currentSession;
    if (activeSession != null && !_hasCheckedStartupRecovery) {
      _hasCheckedStartupRecovery = true;
      await _handleSessionRecovery(activeSession);
    } else if (sessionProvider.currentSession == null) {
      _hasCheckedStartupRecovery = true;
      await sessionProvider.startNewSession();
    }

    if (!mounted) return;
    await _initCamera();
  }

  Future<void> _handleSessionRecovery(Session activeSession) async {
    final categoryProvider = context.read<CategoryProvider>();
    final sessionProvider = context.read<SessionProvider>();
    final photoProvider = context.read<PhotoProvider>();

    final action = await SessionRecoveryDialog.show(
      context,
      session: activeSession,
      photoCount: sessionProvider.sessionPhotoCount,
      category: categoryProvider.categoryById(activeSession.activeCategoryId),
    );

    if (!mounted || action == null) return;

    switch (action) {
      case SessionRecoveryAction.continueSession:
        break;
      case SessionRecoveryAction.endSession:
        String? batchCategoryId;
        if (activeSession.isBatchMode &&
            sessionProvider.sessionPhotoCount > 0) {
          final result = await BatchAssignSheet.show(
            context,
            photoCount: sessionProvider.sessionPhotoCount,
          );
          if (result == null || !result.confirmed) {
            if (mounted) {
              await _handleSessionRecovery(activeSession);
            }
            return;
          }
          batchCategoryId = result.categoryId;
        }
        await sessionProvider.endCurrentSession(
          batchCategoryId: batchCategoryId,
        );
        await photoProvider.loadPhotos();
        await sessionProvider.startNewSession();
        break;
      case SessionRecoveryAction.discardSession:
        final confirmed = await _confirmDiscardSession(
          sessionProvider.sessionPhotoCount,
        );
        if (confirmed == true) {
          await sessionProvider.discardCurrentSession();
          await photoProvider.loadPhotos();
          await sessionProvider.startNewSession();
        } else if (mounted) {
          await _handleSessionRecovery(activeSession);
        }
        break;
    }
  }

  Future<bool?> _confirmDiscardSession(int photoCount) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hủy phiên chụp?'),
        content: Text(
          photoCount > 0
              ? 'Toàn bộ $photoCount ảnh trong phiên này sẽ bị xóa.'
              : 'Phiên chụp hiện tại sẽ bị hủy bỏ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hủy phiên'),
          ),
        ],
      ),
    );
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
        _cameraError =
            'Không thể khởi tạo camera. Vui lòng kiểm tra quyền truy cập.';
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

  Future<bool> _finishCurrentSession() async {
    if (_isEnding) return false;
    final sessionProvider = context.read<SessionProvider>();
    final photoProvider = context.read<PhotoProvider>();
    final session = sessionProvider.currentSession;

    if (session == null) return true;

    if (sessionProvider.sessionPhotoCount == 0) {
      setState(() => _isEnding = true);
      await sessionProvider.discardCurrentSession();
      if (mounted) setState(() => _isEnding = false);
      return true;
    }

    String? batchCategoryId;
    if (session.isBatchMode) {
      final result = await BatchAssignSheet.show(
        context,
        photoCount: sessionProvider.sessionPhotoCount,
      );
      if (result == null || !result.confirmed) {
        return false;
      }
      batchCategoryId = result.categoryId;
    }

    if (!mounted) return false;
    setState(() => _isEnding = true);
    await sessionProvider.endCurrentSession(batchCategoryId: batchCategoryId);
    await photoProvider.loadPhotos();
    if (mounted) setState(() => _isEnding = false);
    return true;
  }

  Future<void> _endAndStartFresh() async {
    final completed = await _finishCurrentSession();
    if (!completed || !mounted) return;

    await context.read<SessionProvider>().startNewSession();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu phiên chụp')),
    );
  }

  Future<void> _openGallery() async {
    final completed = await _finishCurrentSession();
    if (!completed || !mounted) return;

    await Navigator.of(context).pushNamed(AppRoutes.gallery);
    if (!mounted) return;

    final sessionProvider = context.read<SessionProvider>();
    if (sessionProvider.currentSession == null) {
      await sessionProvider.startNewSession();
    }
  }

  Future<void> _addNewCategory() async {
    final created = await AddCategoryDialog.show(context);
    if (created != null && mounted) {
      await context.read<SessionProvider>().setActiveCategory(created.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final sessionProvider = context.watch<SessionProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final session = sessionProvider.currentSession;
    final activeCategory = session != null
        ? categoryProvider.categoryById(session.activeCategoryId)
        : null;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF09090B) : const Color(0xFFF4F4F5),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: _buildCameraPreview(isDark),
            ),
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Column(
                children: [
                  Row(
                    children: [
                      _HeaderActionButton(
                        icon: Icons.photo_library_outlined,
                        tooltip: 'Thư viện ảnh',
                        onPressed: _isEnding ? null : _openGallery,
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
                      const SizedBox(width: 6),
                      _HeaderActionButton(
                        icon: Icons.add,
                        tooltip: 'Tạo nhãn mới',
                        onPressed: _isEnding ? null : _addNewCategory,
                      ),
                      const SizedBox(width: 6),
                      _HeaderActionButton(
                        icon: themeProvider.isDarkMode
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        tooltip: themeProvider.isDarkMode
                            ? 'Chế độ sáng'
                            : 'Chế độ tối',
                        onPressed: themeProvider.toggleTheme,
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        height: 40,
                        child: FilledButton(
                          onPressed: _isEnding ? null : _endAndStartFresh,
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark
                                ? Colors.white
                                : const Color(0xFF09090B),
                            foregroundColor: isDark
                                ? const Color(0xFF09090B)
                                : Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: _isEnding
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Xong',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                        ),
                      ),
                    ],
                  ),
                  if (session != null) ...[
                    const SizedBox(height: 8),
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
    );
  }

  Widget _buildCameraPreview(bool isDark) {
    if (_isInitializingCamera) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: isDark ? Colors.white : const Color(0xFF09090B),
            ),
            const SizedBox(height: 12),
            Text(
              'Đang mở camera...',
              style: TextStyle(
                color: isDark ? Colors.white70 : const Color(0xFF52525B),
              ),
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
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF18181B) : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF27272A)
                    : const Color(0xFFE4E4E7),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.no_photography_outlined,
                  color: isDark
                      ? const Color(0xFFA1A1AA)
                      : const Color(0xFF71717A),
                  size: 48,
                ),
                const SizedBox(height: 14),
                Text(
                  'Không thể truy cập camera',
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF09090B),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  _cameraError ??
                      'Thiết bị không có camera hoặc chưa được cấp quyền.',
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFFA1A1AA)
                        : const Color(0xFF52525B),
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _initCamera,
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            isDark ? Colors.white : const Color(0xFF09090B),
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF3F3F46)
                              : const Color(0xFFD4D4D8),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Thử lại'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: _openGallery,
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            isDark ? Colors.white : const Color(0xFF09090B),
                        foregroundColor:
                            isDark ? const Color(0xFF09090B) : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Xem thư viện'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Center(
      child: CameraPreview(_cameraService.controller!),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: 40,
      height: 40,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: isDark ? const Color(0xFF18181B) : Colors.white,
          foregroundColor: isDark ? Colors.white : const Color(0xFF09090B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(
              color: isDark
                  ? const Color(0xFF3F3F46)
                  : const Color(0xFFD4D4D8),
            ),
          ),
        ),
        icon: Icon(icon, size: 20),
      ),
    );
  }
}
