import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/app/routes/app_routes.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Repic'),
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
        icon: const Icon(Icons.camera_alt_outlined),
        label: const Text('Chụp ảnh'),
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
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            FilterChip(
              label: const Text('Tất cả'),
              selected: isAllSelected,
              onSelected: (_) => photoProvider.filterByCategory(null),
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('Chưa phân loại'),
              selected: photoProvider.uncategorizedOnly,
              onSelected: (_) => photoProvider.filterByCategory(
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
                child: FilterChip(
                  avatar: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Color(category.colorValue),
                      shape: BoxShape.circle,
                    ),
                  ),
                  label: Text(category.name),
                  selected: isSelected,
                  onSelected: (_) => photoProvider.filterByCategory(category.id),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 12),
              Text(
                'Đã xảy ra lỗi: ${photoProvider.error}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => photoProvider.loadPhotos(),
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (photoProvider.photos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.photo_library_outlined,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                'Chưa có ảnh nào',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Nhấn nút "Chụp ảnh" bên dưới để bắt đầu lưu ảnh theo ngữ cảnh.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: AppConstants.gridColumns,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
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
  }
}
