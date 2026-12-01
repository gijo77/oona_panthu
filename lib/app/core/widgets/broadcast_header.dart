import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Screen header in the 2026 "Broadcast" style: pitch-green gradient, a
/// slashed bottom edge, faint diagonal scanlines and a dashed ball-stitch
/// circle. Drop-in replacement for the old gradient `Container` headers.
class BroadcastHeader extends StatelessWidget {
  const BroadcastHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 24, 20, 44),
    this.cut = 24,
  });

  final Widget child;

  /// Inner padding. Keep the bottom at least [cut] + 16 so content clears
  /// the slashed edge.
  final EdgeInsetsGeometry padding;

  /// Height of the diagonal cut at the bottom-left corner.
  final double cut;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _SlashClipper(cut),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        child: CustomPaint(
          painter: const _TexturePainter(),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _SlashClipper extends CustomClipper<Path> {
  const _SlashClipper(this.cut);
  final double cut;

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height - cut)
    ..close();

  @override
  bool shouldReclip(_SlashClipper old) => old.cut != cut;
}

class _TexturePainter extends CustomPainter {
  const _TexturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Diagonal scanlines.
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 2;
    const gap = 14.0;
    for (double x = -size.height; x < size.width + size.height; x += gap) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height * 0.466, 0),
        line,
      );
    }

    // Dashed ball-stitch circle, top-right.
    final center = Offset(size.width - 20, 0);
    const radius = 120.0;
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const dashes = 36;
    for (var i = 0; i < dashes; i++) {
      final start = (2 * math.pi / dashes) * i;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        (2 * math.pi / dashes) * 0.55,
        false,
        dash,
      );
    }
  }

  @override
  bool shouldRepaint(_TexturePainter old) => false;
}
