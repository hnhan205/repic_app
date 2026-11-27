import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/app/routes/app_routes.dart';
import 'package:repic_app/app/theme/app_theme.dart';
import 'package:repic_app/constants/app_constants.dart';
import 'package:repic_app/models/photo/photo.dart';
import 'package:repic_app/providers/category/category_provider.dart';
import 'package:repic_app/providers/photo/photo_provider.dart';
import 'package:repic_app/providers/session/session_provider.dart';
import 'package:repic_app/screens/session/batch_assign_sheet.dart';
import 'package:repic_app/screens/session/session_recovery_dialog.dart';
import 'package:repic_app/widgets/gallery/photo_grid_item.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  bool _hasCheckedRecovery = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  Future<void> _initializeData() async {
    final categoryProvider = context.read<CategoryProvider>();
    final photoProvider = context.read<PhotoProvider>();
    final sessionProvider = context.read<SessionProvider>();

    await Future.wait([
      categoryProvider.loadCategories(),
      photoProvider.loadPhotos(),
      sessionProvider.checkActiveSession(),
    ]);

    if (!mounted || _hasCheckedRecovery) return;
    _hasCheckedRecovery = true;

    final activeSession = sessionProvider.currentSession;
    if (activeSession != null) {
      await _handleSessionRecovery(activeSession);
    }
  }

  Future<void> _handleSessionRecovery(dynamic activeSession) async {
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
        await _openCamera();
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
        break;
      case SessionRecoveryAction.discardSession:
        final confirmed = await _confirmDiscardSession(
          sessionProvider.sessionPhotoCount,
        );
        if (confirmed == true) {
          await sessionProvider.discardCurrentSession();
          await photoProvider.loadPhotos();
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
        title: const Text('Xác nhận hủy phiên?'),
        content: Text(
          photoCount > 0
              ? 'Toàn bộ $photoCount ảnh trong phiên chụp này sẽ bị xóa vĩnh viễn.'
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

  Future<void> _openCamera() async {
    await Navigator.of(context).pushNamed(AppRoutes.camera);
    if (!mounted) return;
    await context.read<PhotoProvider>().loadPhotos();
  }

  Future<void> _openPhotoDetail(Photo photo) async {
    await Navigator.of(context).pushNamed(
      AppRoutes.photoDetail,
      arguments: photo,
    );
    if (!mounted) return;
    await context.read<PhotoProvider>().loadPhotos();
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final photoProvider = context.watch<PhotoProvider>();
    final photoCount = photoProvider.photos.length;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.camera_enhance_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Repic'),
                Text(
                  'Ảnh theo ngữ cảnh',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade600,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.primaryColor.withValues(alpha: 0.2),
              ),
            ),
            child: Text(
              '$photoCount ảnh',
              style: const TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(categoryProvider, photoProvider),
          Expanded(
            child: _buildBody(categoryProvider, photoProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCamera,
        icon: const Icon(Icons.camera_alt_rounded),
        label: const Text(
          'Chụp ảnh',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildFilterBar(
    CategoryProvider categoryProvider,
    PhotoProvider photoProvider,
  ) {
    final isAllSelected =
        photoProvider.selectedCategoryId == null &&
        !photoProvider.uncategorizedOnly;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _CategoryFilterPill(
              label: 'Tất cả',
              selected: isAllSelected,
              accentColor: AppTheme.secondaryColor,
              onTap: () => photoProvider.filterByCategory(null),
            ),
            const SizedBox(width: 8),
            _CategoryFilterPill(
              label: 'Chưa phân loại',
              selected: photoProvider.uncategorizedOnly,
              accentColor: AppTheme.uncategorizedBorderColor,
              onTap: () => photoProvider.filterByCategory(
                null,
                uncategorizedOnly: true,
              ),
            ),
            ...categoryProvider.categories.map((category) {
              final isSelected =
                  !photoProvider.uncategorizedOnly &&
                  photoProvider.selectedCategoryId == category.id;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: _CategoryFilterPill(
                  label: category.name,
                  selected: isSelected,
                  accentColor: Color(category.colorValue),
                  showDot: true,
                  onTap: () => photoProvider.filterByCategory(category.id),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    CategoryProvider categoryProvider,
    PhotoProvider photoProvider,
  ) {
    if (photoProvider.isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (photoProvider.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.red.shade100),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.error_outline_rounded,
                    size: 36,
                    color: Colors.redAccent,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Đã xảy ra lỗi: ${photoProvider.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => photoProvider.loadPhotos(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (photoProvider.photos.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(
                    Icons.photo_library_rounded,
                    size: 38,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Chưa có ảnh nào ở đây',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.secondaryColor,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Chụp nhanh tài liệu, bài giảng hoặc hóa đơn và gắn viền màu để tìm lại trong vài giây.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    height: 1.45,
                  ),
                ),
                if (categoryProvider.categories.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: categoryProvider.categories.map((cat) {
                      final color = Color(cat.colorValue);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: color.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              cat.name,
                              style: TextStyle(
                                color: color,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _openCamera,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text(
                      'Mở Camera chụp ngay',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 1000
            ? 5
            : width >= 700
                ? 4
                : AppConstants.gridColumns;

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: photoProvider.photos.length,
          itemBuilder: (context, index) {
            final photo = photoProvider.photos[index];
            final category = categoryProvider.categoryById(photo.categoryId);
            return PhotoGridItem(
              photo: photo,
              category: category,
              onTap: () => _openPhotoDetail(photo),
            );
          },
        );
      },
    );
  }
}

class _CategoryFilterPill extends StatelessWidget {
  const _CategoryFilterPill({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
    this.showDot = false,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? accentColor : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? accentColor : const Color(0xFFE2E8F0),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showDot) ...[
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF334155),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
