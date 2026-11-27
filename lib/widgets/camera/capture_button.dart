import 'package:flutter/material.dart';

class CaptureButton extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final canTap = enabled && !isCapturing && onPressed != null;

    return GestureDetector(
      onTap: canTap ? onPressed : null,
      child: Opacity(
        opacity: canTap || isCapturing ? 1.0 : 0.45,
        child: Container(
          width: 76,
          height: 76,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: 4,
            ),
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: isCapturing
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Colors.black87,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
