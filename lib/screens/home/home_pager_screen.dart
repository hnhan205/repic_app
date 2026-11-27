import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/providers/photo/photo_provider.dart';
import 'package:repic_app/screens/camera/camera_screen.dart';
import 'package:repic_app/screens/gallery/gallery_screen.dart';

class HomePagerScreen extends StatefulWidget {
  const HomePagerScreen({super.key});

  @override
  State<HomePagerScreen> createState() => _HomePagerScreenState();
}

class _HomePagerScreenState extends State<HomePagerScreen> {
  final PageController _pageController = PageController(initialPage: 0);
  bool _isSelectionMode = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToGallery() {
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToCamera() {
    _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _handleSelectionModeChanged(bool isSelectionMode) {
    if (_isSelectionMode == isSelectionMode) return;
    setState(() {
      _isSelectionMode = isSelectionMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: _pageController,
      physics: _isSelectionMode
          ? const NeverScrollableScrollPhysics()
          : const BouncingScrollPhysics(),
      onPageChanged: (index) {
        if (index == 1) {
          context.read<PhotoProvider>().loadPhotos();
        }
      },
      children: [
        CameraScreen(
          onOpenGallery: _goToGallery,
        ),
        GalleryScreen(
          onOpenCamera: _goToCamera,
          onSelectionModeChanged: _handleSelectionModeChanged,
        ),
      ],
    );
  }
}
