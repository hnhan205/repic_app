import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:repic_app/app/theme/app_theme.dart';
import 'package:repic_app/models/category/category.dart';
import 'package:repic_app/models/photo/photo.dart';

class PhotoGridItem extends StatelessWidget {
  const PhotoGridItem({
    super.key,
    required this.photo,
    required this.category,
    required this.onTap,
    this.onLongPress,
    this.isSelectionMode = false,
    this.isSelected = false,
  });

  final Photo photo;
  final Category? category;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isSelectionMode;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final borderColor = category != null
        ? Color(category!.colorValue)
        : AppTheme.uncategorizedBorderColor;
    final isUncategorized = category == null;

    return AnimatedScale(
      scale: isSelected ? 0.92 : 1.0,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(6),
          child: CustomPaint(
            foregroundPainter: isUncategorized && !isSelected
                ? _DashedBorderPainter(
                    color: borderColor,
                    strokeWidth: 2,
                    radius: 6,
                  )
                : null,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: isSelected
                    ? Border.all(
                        color: AppTheme.accentBlue,
                        width: 3,
                      )
                    : (isUncategorized
                        ? null
                        : Border.all(
                            color: borderColor,
                            width: 3,
                          )),
                color: const Color(0xFF27272A),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'photo_${photo.id}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        isUncategorized && !isSelected ? 4 : 3,
                      ),
                      child: Image.file(
                        File(photo.imagePath),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.broken_image_outlined,
                                color: Color(0xFFA1A1AA),
                                size: 24,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Lỗi ảnh',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFFA1A1AA),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  if (isSelected)
                    Container(
                      color: AppTheme.accentBlue.withValues(alpha: 0.22),
                    ),
                  if (photo.note != null && photo.note!.trim().isNotEmpty)
                    Positioned(
                      left: 6,
                      top: 6,
                      right: isSelectionMode ? 32 : 6,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            photo.note!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: category != null
                            ? Color(category!.colorValue)
                            : const Color(0xFF09090B).withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        category?.name ?? 'Chưa gán',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (isSelectionMode)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.accentBlue
                              : const Color(0xFF09090B).withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: Colors.white,
                            width: 1.5,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check,
                                size: 15,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dashWidth;
        canvas.drawPath(
          metric.extractPath(distance, next.clamp(0.0, metric.length)),
          paint,
        );
        distance = next + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}
