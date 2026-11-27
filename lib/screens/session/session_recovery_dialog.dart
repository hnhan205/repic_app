import 'package:flutter/material.dart';
import 'package:repic_app/models/category/category.dart';
import 'package:repic_app/models/session/session.dart';

enum SessionRecoveryAction {
  continueSession,
  endSession,
  discardSession,
}

class SessionRecoveryDialog extends StatelessWidget {
  const SessionRecoveryDialog({
    super.key,
    required this.session,
    required this.photoCount,
    this.category,
  });

  final Session session;
  final int photoCount;
  final Category? category;

  static Future<SessionRecoveryAction?> show(
    BuildContext context, {
    required Session session,
    required int photoCount,
    Category? category,
  }) {
    return showDialog<SessionRecoveryAction>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SessionRecoveryDialog(
        session: session,
        photoCount: photoCount,
        category: category,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final modeLabel =
        session.isBatchMode ? 'Gán sau' : (category?.name ?? 'Đã chọn');

    return AlertDialog(
      title: const Text(
        'Phiên chụp chưa kết thúc',
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Đang có phiên chụp dở dang với $photoCount ảnh.'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF27272A)
                  : const Color(0xFFF4F4F5),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF3F3F46)
                    : const Color(0xFFE4E4E7),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  session.isBatchMode
                      ? Icons.layers_outlined
                      : Icons.label_outline,
                  size: 16,
                  color: category != null
                      ? Color(category!.colorValue)
                      : Colors.amber.shade700,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Chế độ: $modeLabel',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.end,
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(SessionRecoveryAction.discardSession),
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: const Text('Hủy bỏ'),
        ),
        OutlinedButton(
          onPressed: () =>
              Navigator.of(context).pop(SessionRecoveryAction.endSession),
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          child: const Text('Kết thúc & gán'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(SessionRecoveryAction.continueSession),
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          child: const Text('Tiếp tục'),
        ),
      ],
    );
  }
}
