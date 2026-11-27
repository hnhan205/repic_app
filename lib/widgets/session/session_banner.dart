import 'package:flutter/material.dart';
import 'package:repic_app/models/category/category.dart';
import 'package:repic_app/models/session/session.dart';

class SessionBanner extends StatelessWidget {
  const SessionBanner({
    super.key,
    required this.session,
    required this.category,
    required this.photoCount,
  });

  final Session session;
  final Category? category;
  final int photoCount;

  @override
  Widget build(BuildContext context) {
    final isBatch = session.isBatchMode;
    final accentColor = isBatch || category == null
        ? Colors.amber
        : Color(category!.colorValue);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.8),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isBatch
                  ? 'Chế độ: Chụp trước gán sau (Batch)'
                  : 'Chế độ: ${category?.name ?? 'Đã chọn'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$photoCount ảnh',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
