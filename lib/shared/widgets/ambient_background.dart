import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Soft, low contrast moving color fields behind the app's translucent surfaces.
class AmbientBackground extends StatefulWidget {
  const AmbientBackground({required this.child, super.key});

  final Widget child;

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion && _motion.isAnimating) _motion.stop();
    if (!reduceMotion && !_motion.isAnimating) _motion.repeat(reverse: true);

    final base = isDark ? AppTheme.darkBackground : AppTheme.lightBackground;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: base,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                base,
                isDark ? const Color(0xFF191C20) : const Color(0xFFFFFCF9),
                isDark ? const Color(0xFF141719) : const Color(0xFFF0E7DE),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: reduceMotion
                ? CustomPaint(
                    painter: _AmbientPatternPainter(
                      progress: 0,
                      accent: Theme.of(context).colorScheme.primary,
                      isDark: isDark,
                    ),
                  )
                : AnimatedBuilder(
                    animation: _motion,
                    builder: (context, _) {
                      final t = Curves.easeInOut.transform(_motion.value);
                      return CustomPaint(
                        painter: _AmbientPatternPainter(
                          progress: t,
                          accent: Theme.of(context).colorScheme.primary,
                          isDark: isDark,
                        ),
                      );
                    },
                  ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AmbientPatternPainter extends CustomPainter {
  const _AmbientPatternPainter({
    required this.progress,
    required this.accent,
    required this.isDark,
  });

  final double progress;
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = isDark ? 0.075 : 0.12;
    final line = Paint()
      ..color = accent.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // Fine, drifting arcs give the plain canvas a quiet, branded structure.
    final drift = math.sin(progress * math.pi * 2) * 13;
    final center = Offset(size.width * 1.06 + drift, size.height * 0.14);
    for (var i = 0; i < 4; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 112 + i * 23),
        math.pi * 0.48,
        math.pi * 0.72,
        false,
        line,
      );
    }

    final lowerSweep = Path()
      ..moveTo(-24, size.height * 0.83 + drift)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.72 + drift,
        size.width * 0.26,
        size.height * 0.98 - drift,
        size.width * 0.56,
        size.height * 0.88,
      )
      ..cubicTo(
        size.width * 0.76,
        size.height * 0.81,
        size.width * 0.89,
        size.height * 0.94,
        size.width + 24,
        size.height * 0.78 - drift,
      );
    canvas.drawPath(lowerSweep, line);

    final dotPaint = Paint()
      ..color = accent.withValues(alpha: isDark ? 0.09 : 0.15);
    final dotOrigin = Offset(size.width * 0.08, size.height * 0.69 + drift);
    for (var row = 0; row < 4; row++) {
      for (var column = 0; column < 5; column++) {
        canvas.drawCircle(
          dotOrigin + Offset(column * 12, row * 12),
          1.15,
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientPatternPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.isDark != isDark;
}
