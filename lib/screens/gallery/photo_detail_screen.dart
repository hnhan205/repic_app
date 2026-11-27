import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/models/photo/photo.dart';
import 'package:repic_app/providers/category/category_provider.dart';
import 'package:repic_app/providers/photo/photo_provider.dart';

class PhotoDetailScreen extends StatefulWidget {
  const PhotoDetailScreen({
    super.key,
    required this.photo,
  });

  final Photo photo;

  @override
  State<PhotoDetailScreen> createState() => _PhotoDetailScreenState();
}

class _PhotoDetailScreenState extends State<PhotoDetailScreen> {
  late String? _currentCategoryId;
  bool _isUpdating = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _currentCategoryId = widget.photo.categoryId;
  }

  Future<void> _updateCategory(String? newCategoryId) async {
    if (_isUpdating || _currentCategoryId == newCategoryId) return;

    setState(() => _isUpdating = true);
    final photoProvider = context.read<PhotoProvider>();
    await photoProvider.updatePhotoCategory(widget.photo.id, newCategoryId);

    if (!mounted) return;
    setState(() {
      _isUpdating = false;
      if (photoProvider.error == null) {
        _currentCategoryId = newCategoryId;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          photoProvider.error == null
              ? 'Đã cập nhật nhãn'
              : 'Lỗi: ${photoProvider.error}',
        ),
      ),
    );
  }

  Future<void> _confirmAndDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa ảnh?'),
        content: const Text(
          'Ảnh này sẽ bị xóa vĩnh viễn khỏi thiết bị.',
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
    await photoProvider.deletePhoto(widget.photo);

    if (!mounted) return;
    if (photoProvider.error != null) {
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể xóa ảnh: ${photoProvider.error}')),
      );
      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final categories = categoryProvider.categories;
    final currentCategory = categoryProvider.categoryById(_currentCategoryId);
    final formattedDate =
        DateFormat('dd/MM/yyyy HH:mm').format(widget.photo.createdAt);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF09090B),
        foregroundColor: Colors.white,
        title: const Text(
          'Chi tiết ảnh',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            onPressed: _isDeleting ? null : _confirmAndDelete,
            icon: _isDeleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.delete_outline),
            tooltip: 'Xóa ảnh',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: Hero(
                  tag: 'photo_${widget.photo.id}',
                  child: Image.file(
                    File(widget.photo.imagePath),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            color: Colors.white54,
                            size: 56,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Không thể hiển thị ảnh',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF18181B) : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? const Color(0xFF27272A)
                      : const Color(0xFFE4E4E7),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 15,
                        color: Color(0xFF71717A),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formattedDate,
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFFA1A1AA)
                              : const Color(0xFF52525B),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: currentCategory != null
                              ? Color(currentCategory.colorValue)
                              : (isDark
                                  ? const Color(0xFF27272A)
                                  : const Color(0xFFE4E4E7)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          currentCategory?.name ?? 'Chưa gán',
                          style: TextStyle(
                            color: currentCategory != null
                                ? Colors.white
                                : (isDark
                                    ? Colors.white
                                    : const Color(0xFF09090B)),
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Chưa gán'),
                        selected: _currentCategoryId == null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        onSelected: _isUpdating
                            ? null
                            : (_) => _updateCategory(null),
                      ),
                      ...categories.map(
                        (category) => ChoiceChip(
                          avatar: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: Color(category.colorValue),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          label: Text(category.name),
                          selected: _currentCategoryId == category.id,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          onSelected: _isUpdating
                              ? null
                              : (_) => _updateCategory(category.id),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
