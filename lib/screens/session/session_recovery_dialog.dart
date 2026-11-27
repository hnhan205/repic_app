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
    final modeLabel = session.isBatchMode
        ? 'Chụp trước gán sau (Batch)'
        : (category?.name ?? 'Danh mục đã chọn');

    return AlertDialog(
      title: const Text('Phát hiện phiên chụp chưa kết thúc'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bạn đang có một phiên chụp dở dang với $photoCount ảnh.',
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  session.isBatchMode
                      ? Icons.auto_awesome_motion_outlined
                      : Icons.label_outline,
                  size: 18,
                  color: category != null
                      ? Color(category!.colorValue)
                      : Colors.amber.shade800,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Chế độ: $modeLabel',
                    style: const TextStyle(fontWeight: FontWeight.w600),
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
          child: const Text('Kết thúc & gán nhãn'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(SessionRecoveryAction.continueSession),
          child: const Text('Tiếp tục chụp'),
        ),
      ],
    );
  }
}
