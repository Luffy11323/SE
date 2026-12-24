// lib/widgets/brand_logo.dart
// Crisp vector emblem matching the Self Evaluator app icon and UI mockups:
// segmented emerald/gold ring with crescent moon and 4-point star.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:self_evaluator/constants/colors.dart';

class BrandLogo extends StatelessWidget {
  final double size;
  final bool monochrome;

  const BrandLogo({
    super.key,
    this.size = 76,
    this.monochrome = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandLogoPainter(monochrome: monochrome),
      ),
    );
  }
}

class _BrandLogoPainter extends CustomPainter {
  final bool monochrome;
  const _BrandLogoPainter({required this.monochrome});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.44;
    final stroke = math.max(1.8, size.width * 0.036);

    final emeraldColor = monochrome
        ? Colors.white.withValues(alpha: 0.72)
        : AppColors.accentGreen;
    final goldColor = monochrome
        ? Colors.white.withValues(alpha: 0.55)
        : AppColors.accentAmber;

    // Subtle segmented outer ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    // Top-left teal/emerald arc
    ringPaint.color = emeraldColor.withValues(alpha: monochrome ? 0.45 : 0.65);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      math.pi * 0.85,
      math.pi * 0.58,
      false,
      ringPaint,
    );

    // Bottom-right gold arc
    ringPaint.color = goldColor.withValues(alpha: monochrome ? 0.4 : 0.7);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      math.pi * 0.12,
      math.pi * 0.62,
      false,
      ringPaint,
    );

    // Inner broken arc
    final innerR = r * 0.77;
    ringPaint.strokeWidth = stroke * 0.85;
    ringPaint.color = emeraldColor.withValues(alpha: monochrome ? 0.35 : 0.55);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: innerR),
      math.pi * 0.58,
      math.pi * 0.48,
      false,
      ringPaint,
    );
    ringPaint.color = goldColor.withValues(alpha: monochrome ? 0.3 : 0.5);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: innerR),
      math.pi * 1.15,
      math.pi * 0.25,
      false,
      ringPaint,
    );

    // Crescent outline
    final moonCenter = Offset(cx - size.width * 0.03, cy + size.height * 0.03);
    final moonR = size.width * 0.20;
    final outerCircle = Path()
      ..addOval(Rect.fromCircle(center: moonCenter, radius: moonR));
    final cutoutCircle = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(moonCenter.dx + moonR * 0.46, moonCenter.dy - moonR * 0.30),
        radius: moonR * 0.82,
      ));
    final crescent = Path.combine(PathOperation.difference, outerCircle, cutoutCircle);

    final crescentPaint = Paint()
      ..color = emeraldColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 1.05
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(crescent, crescentPaint);

    // Four-point star at upper right
    final starCenter = Offset(cx + size.width * 0.24, cy - size.height * 0.24);
    final starR = size.width * 0.14;
    final innerStarR = starR * 0.34;
    final star = Path();
    for (int i = 0; i < 8; i++) {
      final rad = i.isEven ? starR : innerStarR;
      final angle = i * math.pi / 4 - math.pi / 2;
      final pt = Offset(
        starCenter.dx + rad * math.cos(angle),
        starCenter.dy + rad * math.sin(angle),
      );
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    final starPaint = Paint()
      ..color = goldColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.95
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(star, starPaint);
  }

  @override
  bool shouldRepaint(covariant _BrandLogoPainter oldDelegate) =>
      oldDelegate.monochrome != monochrome;
}
