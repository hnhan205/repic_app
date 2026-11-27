import 'package:flutter/material.dart';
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
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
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

    await Future.wait([
      if (categoryProvider.categories.isEmpty) categoryProvider.loadCategories(),
      photoProvider.loadPhotos(),
    ]);
  }

  void _openCamera() {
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

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final photoProvider = context.watch<PhotoProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final photoCount = photoProvider.photos.length;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        title: const Text('REPIC'),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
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
          const SizedBox(width: 8),
          IconButton(
            onPressed: themeProvider.toggleTheme,
            tooltip: themeProvider.isDarkMode ? 'Chế độ sáng' : 'Chế độ tối',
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
          Expanded(
            child: _buildBody(categoryProvider, photoProvider, isDark),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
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
            const SizedBox(width: 8),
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 1000
            ? 5
            : width >= 700
                ? 4
                : AppConstants.gridColumns;

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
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
        child: Container(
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
