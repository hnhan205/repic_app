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
  });

  final Photo photo;
  final Category? category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = category != null
        ? Color(category!.colorValue)
        : AppTheme.uncategorizedBorderColor;
    final isUncategorized = category == null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: CustomPaint(
          foregroundPainter: isUncategorized
              ? _DashedBorderPainter(
                  color: borderColor,
                  strokeWidth: 2,
                  radius: 6,
                )
              : null,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: isUncategorized
                  ? null
                  : Border.all(
                      color: borderColor,
                      width: 3,
                    ),
              color: const Color(0xFF27272A),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(
                  tag: 'photo_${photo.id}',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(isUncategorized ? 4 : 3),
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
              ],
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
