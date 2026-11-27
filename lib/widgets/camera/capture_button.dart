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
    final canTap =
        widget.enabled && !widget.isCapturing && widget.onPressed != null;

    return GestureDetector(
      onTapDown: canTap ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: canTap ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: canTap ? () => setState(() => _isPressed = false) : null,
      onTap: canTap ? widget.onPressed : null,
      child: AnimatedScale(
        scale: _isPressed ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Opacity(
          opacity: canTap || widget.isCapturing ? 1.0 : 0.45,
          child: Container(
            width: 80,
            height: 80,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.black12,
                  width: 1,
                ),
              ),
              child: widget.isCapturing
                  ? const Padding(
                      padding: EdgeInsets.all(18),
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.black87,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt_rounded,
                      color: Color(0xFF0F172A),
                      size: 28,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
