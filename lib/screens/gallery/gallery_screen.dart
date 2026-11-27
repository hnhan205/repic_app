import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/app/routes/app_routes.dart';
import 'package:repic_app/app/theme/app_theme.dart';
import 'package:repic_app/constants/app_constants.dart';
import 'package:repic_app/models/photo/photo.dart';
import 'package:repic_app/providers/category/category_provider.dart';
import 'package:repic_app/providers/photo/photo_provider.dart';
import 'package:repic_app/providers/theme/theme_provider.dart';
import 'package:repic_app/widgets/category/add_category_dialog.dart';
import 'package:repic_app/widgets/gallery/photo_grid_item.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({
    super.key,
    this.onOpenCamera,
    this.onSelectionModeChanged,
  });

  final VoidCallback? onOpenCamera;
  final ValueChanged<bool>? onSelectionModeChanged;

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final ScrollController _scrollController = ScrollController();
  final Set<String> _selectedIds = {};
  bool _isSelectionMode = false;
  bool _isDeleting = false;
  bool _isExporting = false;
  bool _dragSelectValue = true;
  int? _lastDraggedIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    final categoryProvider = context.read<CategoryProvider>();
    final photoProvider = context.read<PhotoProvider>();

    await Future.wait([
      if (categoryProvider.categories.isEmpty) categoryProvider.loadCategories(),
      photoProvider.loadPhotos(),
    ]);
  }

  void _openCamera() {
    if (widget.onOpenCamera != null) {
      widget.onOpenCamera!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.camera);
    }
  }

  Future<void> _openPhotoDetail(Photo photo) async {
    await Navigator.of(context).pushNamed(
      AppRoutes.photoDetail,
      arguments: photo,
    );
    if (!mounted) return;
    await context.read<PhotoProvider>().loadPhotos();
  }

  Future<void> _addCategory() async {
    final created = await AddCategoryDialog.show(context);
    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã tạo nhãn "${created.name}"')),
      );
    }
  }

  void _enterSelectionMode({String? initialPhotoId}) {
    setState(() {
      _isSelectionMode = true;
      if (initialPhotoId != null) {
        _selectedIds.add(initialPhotoId);
      }
    });
    widget.onSelectionModeChanged?.call(true);
    HapticFeedback.mediumImpact();
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
      _lastDraggedIndex = null;
    });
    widget.onSelectionModeChanged?.call(false);
  }

  void _togglePhotoSelection(String photoId) {
    setState(() {
      if (_selectedIds.contains(photoId)) {
        _selectedIds.remove(photoId);
      } else {
        _selectedIds.add(photoId);
      }
    });
    HapticFeedback.selectionClick();
  }

  void _selectAll(List<Photo> photos) {
    setState(() {
      if (_selectedIds.length == photos.length) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(photos.map((p) => p.id));
      }
    });
    HapticFeedback.selectionClick();
  }

  Future<void> _deleteSelected(List<Photo> allPhotos) async {
    if (_selectedIds.isEmpty || _isDeleting) return;

    final toDelete =
        allPhotos.where((p) => _selectedIds.contains(p.id)).toList();
    if (toDelete.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Xóa ${toDelete.length} ảnh?'),
        content: const Text(
          'Các ảnh đã chọn sẽ bị xóa vĩnh viễn khỏi thiết bị.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    final photoProvider = context.read<PhotoProvider>();
    await photoProvider.deletePhotos(toDelete);

    if (!mounted) return;
    setState(() => _isDeleting = false);

    if (photoProvider.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi xóa ảnh: ${photoProvider.error}')),
      );
      return;
    }

    _exitSelectionMode();
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã xóa ${toDelete.length} ảnh')),
    );
  }

  Future<void> _exportSelected(List<Photo> allPhotos) async {
    if (_selectedIds.isEmpty || _isExporting || _isDeleting) return;

    final toExport =
        allPhotos.where((p) => _selectedIds.contains(p.id)).toList();
    if (toExport.isEmpty) return;

    setState(() => _isExporting = true);
    try {
      for (final photo in toExport) {
        await Gal.putImage(photo.imagePath, album: 'Repic');
      }

      if (!mounted) return;
      _exitSelectionMode();
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã lưu ${toExport.length} ảnh về bộ sưu tập điện thoại',
          ),
        ),
      );
    } on GalException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể lưu ảnh: ${e.type.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể lưu ảnh: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  int? _hitTestGridIndex({
    required Offset localPosition,
    required double maxWidth,
    required int crossAxisCount,
    required int itemCount,
  }) {
    const padding = 14.0;
    const spacing = 8.0;
    final tileSize =
        (maxWidth - (padding * 2) - ((crossAxisCount - 1) * spacing)) /
            crossAxisCount;
    if (tileSize <= 0) return null;

    final dx = localPosition.dx - padding;
    final scrollOffset =
        _scrollController.hasClients ? _scrollController.offset : 0.0;
    final dy = localPosition.dy + scrollOffset - padding;

    if (dx < 0 || dy < 0) return null;

    final col = (dx / (tileSize + spacing)).floor();
    final row = (dy / (tileSize + spacing)).floor();
    if (col < 0 || col >= crossAxisCount || row < 0) return null;

    final index = row * crossAxisCount + col;
    if (index < 0 || index >= itemCount) return null;
    return index;
  }

  void _handleDragStart(
    DragStartDetails details,
    List<Photo> photos,
    double maxWidth,
    int crossAxisCount,
  ) {
    final index = _hitTestGridIndex(
      localPosition: details.localPosition,
      maxWidth: maxWidth,
      crossAxisCount: crossAxisCount,
      itemCount: photos.length,
    );
    if (index == null) return;

    final photoId = photos[index].id;
    _dragSelectValue = !_selectedIds.contains(photoId);
    _lastDraggedIndex = index;
    _applyDragSelection(photoId);
  }

  void _handleDragUpdate(
    DragUpdateDetails details,
    List<Photo> photos,
    double maxWidth,
    int crossAxisCount,
  ) {
    final index = _hitTestGridIndex(
      localPosition: details.localPosition,
      maxWidth: maxWidth,
      crossAxisCount: crossAxisCount,
      itemCount: photos.length,
    );
    if (index == null || index == _lastDraggedIndex) return;

    _lastDraggedIndex = index;
    _applyDragSelection(photos[index].id);
  }

  void _applyDragSelection(String photoId) {
    setState(() {
      if (_dragSelectValue) {
        _selectedIds.add(photoId);
      } else {
        _selectedIds.remove(photoId);
      }
    });
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final photoProvider = context.watch<PhotoProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final photos = photoProvider.photos;
    final photoCount = photos.length;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        automaticallyImplyLeading: false,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _isSelectionMode
              ? Text(
                  'Đã chọn ${_selectedIds.length} ảnh',
                  key: const ValueKey('selection_title'),
                )
              : Row(
                  key: const ValueKey('normal_title'),
                  children: [
                    IconButton(
                      onPressed: _openCamera,
                      tooltip: 'Quay lại Camera',
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(width: 4),
                    const Text('REPIC'),
                  ],
                ),
        ),
        actions: _isSelectionMode
            ? [
                TextButton(
                  onPressed: photos.isEmpty ? null : () => _selectAll(photos),
                  child: Text(
                    _selectedIds.length == photos.length && photos.isNotEmpty
                        ? 'Bỏ chọn'
                        : 'Chọn hết',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  onPressed:
                      (_isDeleting || _isExporting) ? null : _exitSelectionMode,
                  child: const Text('Hủy'),
                ),
                IconButton(
                  onPressed: (_selectedIds.isEmpty || _isDeleting || _isExporting)
                      ? null
                      : () => _exportSelected(photos),
                  tooltip: 'Lưu về bộ sưu tập',
                  icon: _isExporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton.icon(
                    onPressed: (_selectedIds.isEmpty || _isDeleting || _isExporting)
                        ? null
                        : () => _deleteSelected(photos),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    icon: _isDeleting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.delete_outline, size: 18),
                    label: Text(
                      'Xóa (${_selectedIds.length})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ]
            : [
                if (photoCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: OutlinedButton(
                      onPressed: () => _enterSelectionMode(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 0,
                        ),
                        minimumSize: const Size(0, 34),
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF3F3F46)
                              : const Color(0xFFD4D4D8),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: const Text(
                        'Chọn',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF27272A)
                        : const Color(0xFFF4F4F5),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF3F3F46)
                          : const Color(0xFFE4E4E7),
                    ),
                  ),
                  child: Text(
                    '$photoCount ảnh',
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF09090B),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: themeProvider.toggleTheme,
                  tooltip:
                      themeProvider.isDarkMode ? 'Chế độ sáng' : 'Chế độ tối',
                  icon: Icon(
                    themeProvider.isDarkMode
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                ),
                const SizedBox(width: 6),
              ],
      ),
      body: Column(
        children: [
          _buildFilterBar(categoryProvider, photoProvider, isDark),
          if (_isSelectionMode)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              color: isDark
                  ? const Color(0xFF18181B)
                  : const Color(0xFFEFF6FF),
              child: Text(
                'Vuốt kéo qua các ảnh để chọn nhanh nhiều ảnh cùng lúc',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFA1A1AA)
                      : AppTheme.accentBlue,
                ),
              ),
            ),
          Expanded(
            child: _buildBody(categoryProvider, photoProvider, isDark),
          ),
        ],
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : FloatingActionButton.extended(
              onPressed: _openCamera,
              icon: const Icon(Icons.camera_alt_outlined),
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
    bool isDark,
  ) {
    final isAllSelected =
        photoProvider.selectedCategoryId == null &&
        !photoProvider.uncategorizedOnly;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18181B) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
          ),
          bottom: BorderSide(
            color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            _CategoryFilterPill(
              label: 'Tất cả',
              selected: isAllSelected,
              accentColor:
                  isDark ? Colors.white : const Color(0xFF09090B),
              selectedTextColor:
                  isDark ? const Color(0xFF09090B) : Colors.white,
              isDark: isDark,
              onTap: () => photoProvider.filterByCategory(null),
            ),
            const SizedBox(width: 8),
            // Nút Thêm nhãn đứng ngay sau "Tất cả" và trước các nhãn khác
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _addCategory,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF3F3F46)
                          : const Color(0xFFD4D4D8),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add,
                        size: 16,
                        color: isDark ? Colors.white : const Color(0xFF09090B),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Nhãn',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color:
                              isDark ? Colors.white : const Color(0xFF09090B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _CategoryFilterPill(
              label: 'Chưa gán',
              selected: photoProvider.uncategorizedOnly,
              accentColor: AppTheme.uncategorizedBorderColor,
              selectedTextColor: Colors.white,
              isDark: isDark,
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
                  selectedTextColor: Colors.white,
                  isDark: isDark,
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
    bool isDark,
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
            constraints: const BoxConstraints(maxWidth: 380),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF18181B) : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade400),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 36,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 12),
                Text(
                  'Lỗi: ${photoProvider.error}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => photoProvider.loadPhotos(),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  icon: const Icon(Icons.refresh),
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
            constraints: const BoxConstraints(maxWidth: 400),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.grid_view_outlined,
                  size: 32,
                  color: isDark ? Colors.white : const Color(0xFF09090B),
                ),
                const SizedBox(height: 14),
                Text(
                  'Chưa có ảnh nào',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Chụp ảnh và gắn nhãn màu để tìm lại thông tin quan trọng trong vài giây.',
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFFA1A1AA)
                        : const Color(0xFF52525B),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _openCamera,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text(
                      'Mở Camera',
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

    final photos = photoProvider.photos;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 1000
            ? 5
            : width >= 700
                ? 4
                : AppConstants.gridColumns;

        final grid = GridView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: photos.length,
          itemBuilder: (context, index) {
            final photo = photos[index];
            final category = categoryProvider.categoryById(photo.categoryId);
            final isSelected = _selectedIds.contains(photo.id);
            return PhotoGridItem(
              photo: photo,
              category: category,
              isSelectionMode: _isSelectionMode,
              isSelected: isSelected,
              onTap: () {
                if (_isSelectionMode) {
                  _togglePhotoSelection(photo.id);
                } else {
                  _openPhotoDetail(photo);
                }
              },
              onLongPress: () {
                if (!_isSelectionMode) {
                  _enterSelectionMode(initialPhotoId: photo.id);
                }
              },
            );
          },
        );

        if (!_isSelectionMode) return grid;

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanStart: (details) => _handleDragStart(
            details,
            photos,
            width,
            crossAxisCount,
          ),
          onPanUpdate: (details) => _handleDragUpdate(
            details,
            photos,
            width,
            crossAxisCount,
          ),
          onPanEnd: (_) => _lastDraggedIndex = null,
          child: grid,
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
    required this.selectedTextColor,
    required this.isDark,
    required this.onTap,
    this.showDot = false,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final Color selectedTextColor;
  final bool isDark;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? accentColor
                : (isDark
                    ? const Color(0xFF09090B)
                    : const Color(0xFFF4F4F5)),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected
                  ? accentColor
                  : (isDark
                      ? const Color(0xFF27272A)
                      : const Color(0xFFE4E4E7)),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showDot) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: selected ? selectedTextColor : accentColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? selectedTextColor
                      : (isDark
                          ? const Color(0xFFE4E4E7)
                          : const Color(0xFF27272A)),
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
