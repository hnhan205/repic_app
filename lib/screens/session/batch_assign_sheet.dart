import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/providers/category/category_provider.dart';

class BatchAssignResult {
  const BatchAssignResult({
    required this.confirmed,
    this.categoryId,
  });

  final bool confirmed;
  final String? categoryId;
}

class BatchAssignSheet extends StatelessWidget {
  const BatchAssignSheet({
    super.key,
    required this.photoCount,
  });

  final int photoCount;

  static Future<BatchAssignResult?> show(
    BuildContext context, {
    required int photoCount,
  }) {
    return showModalBottomSheet<BatchAssignResult>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BatchAssignSheet(photoCount: photoCount),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().categories;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Gán danh mục cho $photoCount ảnh',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Chọn một danh mục để áp dụng cho toàn bộ ảnh đã chụp trong phiên này.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                  ),
            ),
            const SizedBox(height: 16),
            ...categories.map(
              (category) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  leading: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Color(category.colorValue),
                      shape: BoxShape.circle,
                    ),
                  ),
                  title: Text(
                    category.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).pop(
                      BatchAssignResult(
                        confirmed: true,
                        categoryId: category.id,
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 4),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pop(
                  const BatchAssignResult(confirmed: true),
                );
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Giữ chưa phân loại'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Quay lại'),
            ),
          ],
        ),
      ),
    );
  }
}
