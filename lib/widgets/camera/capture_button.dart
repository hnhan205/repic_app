import 'package:flutter/material.dart';

class CaptureButton extends StatefulWidget {
  const CaptureButton({
    super.key,
    required this.onPressed,
    this.isCapturing = false,
    this.enabled = true,
  });

  final VoidCallback? onPressed;
  final bool isCapturing;
  final bool enabled;

  @override
  State<CaptureButton> createState() => _CaptureButtonState();
}

class _CaptureButtonState extends State<CaptureButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canTap =
        widget.enabled && !widget.isCapturing && widget.onPressed != null;
    final ringColor = isDark ? Colors.white : const Color(0xFF09090B);
    final innerColor = isDark ? Colors.white : const Color(0xFF09090B);

    return GestureDetector(
      onTapDown: canTap ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: canTap ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: canTap ? () => setState(() => _isPressed = false) : null,
      onTap: canTap ? widget.onPressed : null,
      child: AnimatedScale(
        scale: _isPressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Opacity(
          opacity: canTap || widget.isCapturing ? 1.0 : 0.4,
          child: Container(
            width: 76,
            height: 76,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: ringColor,
                width: 3,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: innerColor,
                shape: BoxShape.circle,
              ),
              child: widget.isCapturing
                  ? Padding(
                      padding: const EdgeInsets.all(18),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: isDark ? const Color(0xFF09090B) : Colors.white,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
