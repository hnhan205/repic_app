import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CaptureButton extends StatefulWidget {
  const CaptureButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.isCapturing = false,
    this.enabled = true,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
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
    final canLongPress = widget.onLongPress != null && !widget.isCapturing;
    final ringColor = isDark ? Colors.white : const Color(0xFF09090B);
    final innerColor = isDark ? Colors.white : const Color(0xFF09090B);

    return GestureDetector(
      onTapDown: (canTap || canLongPress)
          ? (_) => setState(() => _isPressed = true)
          : null,
      onTapUp: (canTap || canLongPress)
          ? (_) => setState(() => _isPressed = false)
          : null,
      onTapCancel: (canTap || canLongPress)
          ? () => setState(() => _isPressed = false)
          : null,
      onTap: canTap
          ? () {
              HapticFeedback.lightImpact();
              widget.onPressed!();
            }
          : null,
      onLongPress: canLongPress
          ? () {
              setState(() => _isPressed = false);
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            }
          : null,
      child: AnimatedScale(
        scale: _isPressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: Opacity(
          opacity: canTap || widget.isCapturing ? 1.0 : 0.45,
          child: Container(
            width: 74,
            height: 74,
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
