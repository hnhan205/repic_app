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
        ? const Color(0xFFFBBF24)
        : Color(category!.colorValue);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF18181B),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: accentColor,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isBatch ? 'Gán sau' : (category?.name ?? 'Đã chọn'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF27272A),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$photoCount ảnh',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
