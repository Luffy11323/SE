// lib/widgets/islamic_pattern_bg.dart
// Subtle Islamic 8-point geometric star lattice painted along the top and bottom
// edges of screens to match the quiet, dignified dark aesthetic.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:self_evaluator/constants/colors.dart';

class IslamicPatternBackground extends StatelessWidget {
  final Widget child;
  final double topHeight;
  final double bottomHeight;
  final double opacity;

  const IslamicPatternBackground({
    super.key,
    required this.child,
    this.topHeight = 200,
    this.bottomHeight = 220,
    this.opacity = 0.08,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primaryDark,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Top geometric edge
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topHeight,
            child: IgnorePointer(
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Colors.transparent],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: CustomPaint(
                  painter: _IslamicStarPainter(opacity: opacity),
                ),
              ),
            ),
          ),
          // Bottom geometric edge
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: bottomHeight,
            child: IgnorePointer(
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.white, Colors.transparent],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: CustomPaint(
                  painter: _IslamicStarPainter(opacity: opacity),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _IslamicStarPainter extends CustomPainter {
  final double opacity;
  const _IslamicStarPainter({required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    const double cell = 112;
    final cols = (size.width / cell).ceil() + 2;
    final rows = (size.height / cell).ceil() + 2;

    for (int r = -1; r < rows; r++) {
      for (int c = -1; c < cols; c++) {
        final cx = c * cell + (r.isOdd ? cell / 2 : 0);
        final cy = r * cell;
        _drawEightPointStar(canvas, Offset(cx, cy), cell * 0.44, paint);
        _drawOctagonRing(canvas, Offset(cx, cy), cell * 0.24, paint);
      }
    }
  }

  void _drawEightPointStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final outer = Path();
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4);
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        outer.moveTo(pt.dx, pt.dy);
      } else {
        outer.lineTo(pt.dx, pt.dy);
      }
    }
    outer.close();
    canvas.drawPath(outer, paint);

    // Two overlapping rotated squares (Rub el Hizb)
    final sqR = radius * 0.72;
    for (final offset in [0.0, math.pi / 4]) {
      final sq = Path();
      for (int i = 0; i < 4; i++) {
        final angle = offset + i * math.pi / 2;
        final pt = Offset(
          center.dx + sqR * math.cos(angle),
          center.dy + sqR * math.sin(angle),
        );
        if (i == 0) {
          sq.moveTo(pt.dx, pt.dy);
        } else {
          sq.lineTo(pt.dx, pt.dy);
        }
      }
      sq.close();
      canvas.drawPath(sq, paint);
    }
  }

  void _drawOctagonRing(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4) + math.pi / 8;
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _IslamicStarPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}
