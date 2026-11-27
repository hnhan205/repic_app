import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/app/routes/app_routes.dart';
import 'package:repic_app/models/category/category.dart';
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

class CameraScreen extends StatefulWidget {
  const CameraScreen({
    super.key,
    this.onOpenGallery,
  });

  final VoidCallback? onOpenGallery;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final CameraService _cameraService = CameraService();
  final TextEditingController _noteController = TextEditingController();
  final FocusNode _noteFocusNode = FocusNode();

  bool _isInitializingCamera = true;
  bool _isSwitchingCamera = false;
  bool _isCapturing = false;
  bool _isEnding = false;
  bool _hasCheckedStartupRecovery = false;
  bool _showShutterFlash = false;
  bool _showQuickTagPicker = false;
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
    if (activeSession != null &&
        sessionProvider.sessionPhotoCount > 0 &&
        !_hasCheckedStartupRecovery) {
      _hasCheckedStartupRecovery = true;
      await _handleSessionRecovery(activeSession);
    } else if (activeSession == null) {
      _hasCheckedStartupRecovery = true;
      await sessionProvider.startNewSession();
    } else {
      _hasCheckedStartupRecovery = true;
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
    _noteController.dispose();
    _noteFocusNode.dispose();
    _cameraService.dispose();
    super.dispose();
  }

  Future<void> _switchCamera() async {
    if (_isInitializingCamera ||
        _isSwitchingCamera ||
        _isCapturing ||
        !_cameraService.canSwitchCamera) {
      return;
    }

    setState(() {
      _isSwitchingCamera = true;
      _cameraError = null;
    });

    try {
      await _cameraService.switchCamera();
      if (!mounted) return;
      if (!_cameraService.isInitialized && _cameraService.errorMessage != null) {
        setState(() {
          _cameraError = _cameraService.errorMessage;
        });
      }
      HapticFeedback.selectionClick();
    } finally {
      if (mounted) {
        setState(() {
          _isSwitchingCamera = false;
        });
      }
    }
  }

  Future<void> _capturePhoto() async {
    if (_showQuickTagPicker) {
      setState(() => _showQuickTagPicker = false);
      return;
    }
    if (_isCapturing || !_cameraService.isInitialized) return;

    final sessionProvider = context.read<SessionProvider>();
    final photoProvider = context.read<PhotoProvider>();
    final session = sessionProvider.currentSession;
    if (session == null) return;

    setState(() {
      _isCapturing = true;
      _showShutterFlash = true;
    });

    Future<void>.delayed(const Duration(milliseconds: 110), () {
      if (mounted) {
        setState(() => _showShutterFlash = false);
      }
    });

    try {
      final tempPath = await _cameraService.takePicture();
      final noteText = _noteController.text.trim();
      await photoProvider.saveCapturedPhoto(
        tempPath,
        session,
        note: noteText.isEmpty ? null : noteText,
      );
      if (photoProvider.error != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi lưu ảnh: ${photoProvider.error}')),
        );
      } else {
        sessionProvider.incrementPhotoCount();
        if (noteText.isNotEmpty && mounted) {
          _noteController.clear();
          _noteFocusNode.unfocus();
        }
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
    if (_showQuickTagPicker) {
      setState(() => _showQuickTagPicker = false);
    }
    final completed = await _finishCurrentSession();
    if (!completed || !mounted) return;

    await context.read<SessionProvider>().startNewSession();
    if (!mounted) return;
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu phiên chụp')),
    );
  }

  Future<void> _quickAssignAndFinish(String? categoryId) async {
    final sessionProvider = context.read<SessionProvider>();
    final photoProvider = context.read<PhotoProvider>();
    final session = sessionProvider.currentSession;
    setState(() => _showQuickTagPicker = false);
    if (session == null) return;

    final isBatchWithPhotos =
        session.isBatchMode && sessionProvider.sessionPhotoCount > 0;

    if (isBatchWithPhotos && categoryId != null) {
      setState(() => _isEnding = true);
      await sessionProvider.endCurrentSession(batchCategoryId: categoryId);
      await photoProvider.loadPhotos();
      await sessionProvider.startNewSession();
      if (!mounted) return;
      setState(() => _isEnding = false);
      HapticFeedback.mediumImpact();
      final catName =
          context.read<CategoryProvider>().categoryById(categoryId)?.name ??
              'nhãn';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã gán "$catName" và lưu phiên')),
      );
      return;
    }

    await sessionProvider.setActiveCategory(categoryId);
    HapticFeedback.selectionClick();
  }

  void _openGallery() {
    if (widget.onOpenGallery != null) {
      widget.onOpenGallery!();
      return;
    }
    Navigator.of(context).pushNamed(AppRoutes.gallery);
  }

  Future<void> _addNewCategory() async {
    final created = await AddCategoryDialog.show(context);
    if (created != null && mounted) {
      await _quickAssignAndFinish(created.id);
    }
  }

  void _toggleQuickTagPicker() {
    setState(() {
      _showQuickTagPicker = !_showQuickTagPicker;
    });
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
    final photoCount = sessionProvider.sessionPhotoCount;

    final barBg = isDark ? const Color(0xFF121215) : const Color(0xFFF1F5F9);
    final borderColor =
        isDark ? const Color(0xFF27272A) : const Color(0xFFCBD5E1);
    final scaffoldBg =
        isDark ? const Color(0xFF09090B) : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: Column(
        children: [
          // 1. TOP BAR (Tối giản: Logo + tạo nhãn + sáng/tối)
          Container(
            decoration: BoxDecoration(
              color: barBg,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 10),
                child: Row(
                  children: [
                    Text(
                      'REPIC',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                    if (activeCategory != null) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Color(activeCategory.colorValue)
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: Color(activeCategory.colorValue),
                          ),
                        ),
                        child: Text(
                          activeCategory.name,
                          style: TextStyle(
                            color: Color(activeCategory.colorValue),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (_cameraService.canSwitchCamera) ...[
                      _BarActionButton(
                        icon: Icons.flip_camera_ios_outlined,
                        tooltip: 'Đổi camera trước / sau',
                        onPressed: (_isInitializingCamera ||
                                _isSwitchingCamera ||
                                _isCapturing ||
                                _isEnding)
                            ? null
                            : _switchCamera,
                      ),
                      const SizedBox(width: 8),
                    ],
                    _BarActionButton(
                      icon: Icons.add,
                      tooltip: 'Tạo nhãn mới',
                      onPressed: _isEnding ? null : _addNewCategory,
                    ),
                    const SizedBox(width: 8),
                    _BarActionButton(
                      icon: themeProvider.isDarkMode
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      tooltip: themeProvider.isDarkMode
                          ? 'Chế độ sáng'
                          : 'Chế độ tối',
                      onPressed: themeProvider.toggleTheme,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. FULL-BLEED CAMERA BODY (lấp đầy 100% giữa 2 thanh bar)
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (_showQuickTagPicker) {
                  setState(() => _showQuickTagPicker = false);
                }
                if (_noteFocusNode.hasFocus) {
                  _noteFocusNode.unfocus();
                }
              },
              child: Container(
                color: isDark
                    ? const Color(0xFF09090B)
                    : const Color(0xFF0F172A),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildCameraPreview(isDark),

                    // Locket-style optional photo context/note pill
                    if (!_showQuickTagPicker)
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 14,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: _LocketNotePill(
                              controller: _noteController,
                              focusNode: _noteFocusNode,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ),
                      ),

                    // Shutter flash effect
                    IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: _showShutterFlash ? 0.8 : 0.0,
                        duration: const Duration(milliseconds: 110),
                        child: Container(color: Colors.white),
                      ),
                    ),

                    // Long-press quick category picker overlay
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.15),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: _showQuickTagPicker
                            ? _QuickTagPicker(
                                key: const ValueKey('quick_picker'),
                                categories: categoryProvider.categories,
                                activeCategoryId: session?.activeCategoryId,
                                isBatchWithPhotos:
                                    (session?.isBatchMode ?? false) &&
                                        photoCount > 0,
                                photoCount: photoCount,
                                isDark: isDark,
                                onSelectCategory: _quickAssignAndFinish,
                                onAddNew: _addNewCategory,
                                onClose: () => setState(
                                  () => _showQuickTagPicker = false,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. BOTTOM BAR (Thư viện bên trái - Nút chụp ở giữa - Xong bên phải)
          Container(
            decoration: BoxDecoration(
              color: barBg,
              border: Border(top: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 76,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            left: 0,
                            child: _BarActionButton(
                              icon: Icons.photo_library_outlined,
                              tooltip: 'Xem thư viện',
                              size: 46,
                              onPressed: _isEnding ? null : _openGallery,
                            ),
                          ),
                          Center(
                            child: CaptureButton(
                              onPressed: _capturePhoto,
                              onLongPress: _toggleQuickTagPicker,
                              isCapturing: _isCapturing,
                              enabled: _cameraService.isInitialized &&
                                  !_isInitializingCamera &&
                                  !_isEnding,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            child: AnimatedScale(
                              scale: photoCount > 0 ? 1.0 : 0.92,
                              duration: const Duration(milliseconds: 160),
                              child: AnimatedOpacity(
                                opacity: photoCount > 0 ? 1.0 : 0.45,
                                duration: const Duration(milliseconds: 160),
                                child: SizedBox(
                                  height: 44,
                                  child: FilledButton(
                                    onPressed: _isEnding || photoCount == 0
                                        ? null
                                        : _endAndStartFresh,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                      foregroundColor: isDark
                                          ? const Color(0xFF09090B)
                                          : Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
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
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Nhấn giữ nút chụp để chọn / gán nhãn nhanh · Lướt trái sang Thư viện',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? const Color(0xFF71717A)
                            : const Color(0xFF64748B),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview(bool isDark) {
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

    final controller = _cameraService.controller;
    if (_cameraError != null ||
        !_cameraService.isInitialized ||
        controller == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 340),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF18181B) : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF27272A)
                    : const Color(0xFFCBD5E1),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.no_photography_outlined,
                  color: isDark
                      ? const Color(0xFFA1A1AA)
                      : const Color(0xFF64748B),
                  size: 40,
                ),
                const SizedBox(height: 12),
                Text(
                  'Không thể truy cập camera',
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 15,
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
                        : const Color(0xFF475569),
                    fontSize: 12.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _initCamera,
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        isDark ? Colors.white : const Color(0xFF0F172A),
                    side: BorderSide(
                      color: isDark
                          ? const Color(0xFF3F3F46)
                          : const Color(0xFFCBD5E1),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  icon: const Icon(Icons.refresh, size: 17),
                  label: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final previewAspect = controller.value.aspectRatio;
        final isPortrait = constraints.maxHeight >= constraints.maxWidth;
        final aspect = isPortrait ? (1 / previewAspect) : previewAspect;

        return SizedBox.expand(
          child: ClipRect(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: constraints.maxWidth,
                height: constraints.maxWidth / aspect,
                child: CameraPreview(controller),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _QuickTagPicker extends StatelessWidget {
  const _QuickTagPicker({
    super.key,
    required this.categories,
    required this.activeCategoryId,
    required this.isBatchWithPhotos,
    required this.photoCount,
    required this.isDark,
    required this.onSelectCategory,
    required this.onAddNew,
    required this.onClose,
  });

  final List<Category> categories;
  final String? activeCategoryId;
  final bool isBatchWithPhotos;
  final int photoCount;
  final bool isDark;
  final ValueChanged<String?> onSelectCategory;
  final VoidCallback onAddNew;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF18181B) : Colors.white;
    final border =
        isDark ? const Color(0xFF3F3F46) : const Color(0xFFCBD5E1);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isBatchWithPhotos
                      ? 'GÁN NHANH CHO $photoCount ẢNH & XONG'
                      : 'CHỌN NHANH NHÃN CHỤP',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: isDark
                        ? const Color(0xFFA1A1AA)
                        : const Color(0xFF475569),
                  ),
                ),
              ),
              GestureDetector(
                onTap: onClose,
                child: Icon(Icons.close, size: 16, color: textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!isBatchWithPhotos)
                _QuickChip(
                  label: 'Gán sau',
                  color: Colors.amber.shade600,
                  selected: activeCategoryId == null,
                  isDark: isDark,
                  onTap: () => onSelectCategory(null),
                ),
              ...categories.map(
                (cat) => _QuickChip(
                  label: cat.name,
                  color: Color(cat.colorValue),
                  selected: !isBatchWithPhotos && activeCategoryId == cat.id,
                  isDark: isDark,
                  onTap: () => onSelectCategory(cat.id),
                ),
              ),
              _QuickChip(
                label: '+ Nhãn',
                color: textPrimary,
                selected: false,
                isDark: isDark,
                isOutlined: true,
                onTap: onAddNew,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.isDark,
    required this.onTap,
    this.isOutlined = false,
  });

  final String label;
  final Color color;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  final bool isOutlined;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? color
                : (isDark
                    ? const Color(0xFF09090B)
                    : const Color(0xFFF1F5F9)),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected
                  ? color
                  : (isOutlined
                      ? color.withValues(alpha: 0.5)
                      : (isDark
                          ? const Color(0xFF27272A)
                          : const Color(0xFFCBD5E1))),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isOutlined) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : (isDark ? Colors.white : const Color(0xFF0F172A)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarActionButton extends StatelessWidget {
  const _BarActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 40,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: isDark ? const Color(0xFF1E1E22) : Colors.white,
          foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: isDark
                  ? const Color(0xFF3F3F46)
                  : const Color(0xFFCBD5E1),
            ),
          ),
        ),
        icon: Icon(icon, size: 20),
      ),
    );
  }
}

class _LocketNotePill extends StatelessWidget {
  const _LocketNotePill({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final hasText = controller.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: hasText ? 0.45 : 0.22),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.edit_note_rounded,
            size: 18,
            color: Colors.white.withValues(alpha: 0.85),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              maxLength: 80,
              maxLines: 1,
              textInputAction: TextInputAction.done,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                isDense: true,
                counterText: '',
                border: InputBorder.none,
                hintText: 'Thêm ngữ cảnh cho ảnh (tùy chọn)...',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
              ),
            ),
          ),
          if (hasText)
            GestureDetector(
              onTap: () {
                controller.clear();
                onChanged('');
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
