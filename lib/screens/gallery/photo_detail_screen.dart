import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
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
  late String? _currentNote;
  bool _isUpdating = false;
  bool _isDeleting = false;
  bool _isSavingToGallery = false;

  @override
  void initState() {
    super.initState();
    _currentCategoryId = widget.photo.categoryId;
    _currentNote = widget.photo.note;
  }

  Future<void> _saveToDeviceGallery() async {
    if (_isSavingToGallery) return;
    setState(() => _isSavingToGallery = true);
    try {
      await Gal.putImage(widget.photo.imagePath, album: 'Repic');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu ảnh về bộ sưu tập điện thoại')),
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
        setState(() => _isSavingToGallery = false);
      }
    }
  }

  Future<void> _editNote() async {
    if (_isUpdating) return;
    final controller = TextEditingController(text: _currentNote ?? '');
    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ngữ cảnh / ghi chú'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'Nhập ngữ cảnh cho bức ảnh này...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          if (_currentNote != null && _currentNote!.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(''),
              child: const Text('Xóa ghi chú'),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(null),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == null || !mounted) return;
    final normalized = result.trim().isEmpty ? null : result.trim();
    if (normalized == _currentNote) return;

    setState(() => _isUpdating = true);
    final photoProvider = context.read<PhotoProvider>();
    await photoProvider.updatePhotoNote(widget.photo.id, normalized);

    if (!mounted) return;
    setState(() {
      _isUpdating = false;
      if (photoProvider.error == null) {
        _currentNote = normalized;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          photoProvider.error == null
              ? 'Đã cập nhật ngữ cảnh'
              : 'Lỗi: ${photoProvider.error}',
        ),
      ),
    );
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
            onPressed: _isSavingToGallery ? null : _saveToDeviceGallery,
            icon: _isSavingToGallery
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download_outlined),
            tooltip: 'Lưu về bộ sưu tập',
          ),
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
            child: Stack(
              fit: StackFit.expand,
              children: [
                InteractiveViewer(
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
                if (_currentNote != null && _currentNote!.trim().isNotEmpty)
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 16,
                    child: Center(
                      child: GestureDetector(
                        onTap: _editNote,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.68),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Text(
                            _currentNote!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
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
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _isUpdating ? null : _editNote,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF27272A)
                                : const Color(0xFFF4F4F5),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_note_rounded,
                                size: 14,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF3F3F46),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                (_currentNote != null &&
                                        _currentNote!.isNotEmpty)
                                    ? 'Sửa ngữ cảnh'
                                    : 'Thêm ngữ cảnh',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white70
                                      : const Color(0xFF3F3F46),
                                ),
                              ),
                            ],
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
