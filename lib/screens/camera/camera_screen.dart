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
import 'package:repic_app/widgets/category/category_dropdown.dart';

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

  bool _isInitializingCamera = true;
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
    _cameraService.dispose();
    super.dispose();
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

    final barBg = isDark ? const Color(0xFF18181B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7);
    final scaffoldBg =
        isDark ? const Color(0xFF09090B) : const Color(0xFFF4F4F5);

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: Column(
        children: [
          // 1. TOP BAR
          Container(
            decoration: BoxDecoration(
              color: barBg,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Row(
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
                  ],
                ),
              ),
            ),
          ),

          // 2. CAMERA PREVIEW AREA (Isolated middle zone, never overlapped)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: GestureDetector(
                onTap: _showQuickTagPicker
                    ? () => setState(() => _showQuickTagPicker = false)
                    : null,
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF18181B)
                        : const Color(0xFFE4E4E7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor, width: 1.2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildCameraPreview(isDark),

                      // Shutter flash effect
                      IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: _showShutterFlash ? 0.8 : 0.0,
                          duration: const Duration(milliseconds: 110),
                          child: Container(color: Colors.white),
                        ),
                      ),

                      // Minimalist corner counter badge
                      Positioned(
                        top: 10,
                        right: 10,
                        child: _CornerPhotoCounter(
                          photoCount: photoCount,
                          category: activeCategory,
                          isBatchMode: session?.isBatchMode ?? true,
                          isDark: isDark,
                        ),
                      ),

                      // Long-press quick category picker overlay
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 10,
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
          ),

          // 3. BOTTOM BAR
          Container(
            decoration: BoxDecoration(
              color: barBg,
              border: Border(top: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 76,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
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
                            right: 4,
                            child: AnimatedScale(
                              scale: photoCount > 0 ? 1.0 : 0.92,
                              duration: const Duration(milliseconds: 160),
                              child: AnimatedOpacity(
                                opacity: photoCount > 0 ? 1.0 : 0.45,
                                duration: const Duration(milliseconds: 160),
                                child: SizedBox(
                                  height: 42,
                                  child: FilledButton(
                                    onPressed: _isEnding || photoCount == 0
                                        ? null
                                        : _endAndStartFresh,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: isDark
                                          ? Colors.white
                                          : const Color(0xFF09090B),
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
                            : const Color(0xFF71717A),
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
          padding: const EdgeInsets.all(20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 340),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF09090B) : Colors.white,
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
                  size: 40,
                ),
                const SizedBox(height: 12),
                Text(
                  'Không thể truy cập camera',
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF09090B),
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
                        : const Color(0xFF52525B),
                    fontSize: 12.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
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
                  icon: const Icon(Icons.refresh, size: 17),
                  label: const Text('Thử lại'),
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

class _CornerPhotoCounter extends StatelessWidget {
  const _CornerPhotoCounter({
    required this.photoCount,
    required this.category,
    required this.isBatchMode,
    required this.isDark,
  });

  final int photoCount;
  final Category? category;
  final bool isBatchMode;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final dotColor = isBatchMode || category == null
        ? Colors.amber.shade500
        : Color(category!.colorValue);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF09090B).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: dotColor.withValues(alpha: 0.85),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 7),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: child,
            ),
            child: Text(
              '$photoCount',
              key: ValueKey<int>(photoCount),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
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
        isDark ? const Color(0xFF3F3F46) : const Color(0xFFD4D4D8);
    final textPrimary = isDark ? Colors.white : const Color(0xFF09090B);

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
                        : const Color(0xFF52525B),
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
                    : const Color(0xFFF4F4F5)),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected
                  ? color
                  : (isOutlined
                      ? color.withValues(alpha: 0.5)
                      : (isDark
                          ? const Color(0xFF27272A)
                          : const Color(0xFFE4E4E7))),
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
                      : (isDark ? Colors.white : const Color(0xFF09090B)),
                ),
              ),
            ],
          ),
        ),
      ),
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
          backgroundColor: isDark ? const Color(0xFF09090B) : const Color(0xFFF4F4F5),
          foregroundColor: isDark ? Colors.white : const Color(0xFF09090B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(
              color: isDark
                  ? const Color(0xFF27272A)
                  : const Color(0xFFE4E4E7),
            ),
          ),
        ),
        icon: Icon(icon, size: 20),
      ),
    );
  }
}
