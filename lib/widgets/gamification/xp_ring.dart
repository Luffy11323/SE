// lib/widgets/gamification/xp_ring.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:self_evaluator/constants/colors.dart';

class XpRing extends StatefulWidget {
  final double progress; // 0.0 to 1.0
  final int currentXp;
  final int targetXp;
  final int level;
  final double size;

  const XpRing({
    super.key,
    required this.progress,
    required this.currentXp,
    required this.targetXp,
    this.level = 1,
    this.size = 64,
  });

  @override
  State<XpRing> createState() => _XpRingState();
}

class _XpRingState extends State<XpRing> with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _progAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _progAnim = Tween<double>(begin: 0, end: widget.progress.clamp(0.0, 1.0))
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void didUpdateWidget(covariant XpRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _progAnim = Tween<double>(
        begin: _progAnim.value,
        end: widget.progress.clamp(0.0, 1.0),
      ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
      _animCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _progAnim,
        builder: (context, child) {
          return CustomPaint(
            painter: _RingPainter(
              progress: _progAnim.value,
              accentColor: AppColors.accentViolet,
              trackColor: AppColors.cardBackground,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'LVL',
                    style: TextStyle(
                      fontSize: widget.size * 0.16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mutedText,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    '${widget.level}',
                    style: TextStyle(
                      fontSize: widget.size * 0.32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textLight,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color accentColor;
  final Color trackColor;

  _RingPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final strokeWidth = size.width * 0.10;
    final radius = (size.width - strokeWidth) / 2;

    // Track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Progress Arc
    final sweepAngle = 2 * math.pi * progress;
    final progressPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          AppColors.accentViolet,
          AppColors.accentGlow,
        ],
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
