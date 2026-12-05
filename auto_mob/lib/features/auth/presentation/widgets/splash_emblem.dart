import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/am_theme_colors.dart';

class SplashEmblem extends StatelessWidget {
  const SplashEmblem({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 720),
      curve: Curves.easeOutCubic,
      child: Text(
        'AutoMob',
        style: TextStyle(
          color: colors.textPrimary,
          fontSize: 33,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.65,
        ),
      ),
      builder: (context, progress, wordmark) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: const Size(156, 106),
            painter: _Mechanism(
              turn: progress * 0.9,
              accent: colors.accent,
              wrenchColor: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Opacity(opacity: 0.35 + progress * 0.65, child: wordmark),
        ],
      ),
    );
  }
}

class _Mechanism extends CustomPainter {
  const _Mechanism({
    required this.turn,
    required this.accent,
    required this.wrenchColor,
  });

  final double turn;
  final Color accent;
  final Color wrenchColor;

  static const _mainAxle = Offset(69, 58);

  static final _wrench = Path()
    ..moveTo(-8, -9)
    ..quadraticBezierTo(1, -14, 11, -5)
    ..lineTo(45, -5)
    ..quadraticBezierTo(52, -5, 52, 0)
    ..quadraticBezierTo(52, 5, 45, 5)
    ..lineTo(11, 5)
    ..quadraticBezierTo(1, 14, -8, 9)
    ..lineTo(-1, 4)
    ..lineTo(-1, -4)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.4
      ..color = accent;

    _drawGear(canvas, const Offset(109, 80), 17, 7, -turn * 10 / 7, outline);
    _drawGear(canvas, _mainAxle, 29, 10, turn, outline);

    // La chiave ruota attorno allo stesso asse della ruota che aziona.
    canvas.save();
    canvas.translate(_mainAxle.dx, _mainAxle.dy);
    canvas.rotate(-2.6 + turn);
    canvas.drawPath(_wrench, Paint()..color = wrenchColor);
    canvas.restore();
  }

  void _drawGear(
    Canvas canvas,
    Offset axle,
    double radius,
    int teeth,
    double angle,
    Paint paint,
  ) {
    final contour = Path();
    for (var point = 0; point < teeth * 4; point++) {
      final direction = angle + point * math.pi / (teeth * 2);
      final crest = point % 4 == 1 || point % 4 == 2;
      final distance = crest ? radius : radius * 0.8;
      final x = axle.dx + math.cos(direction) * distance;
      final y = axle.dy + math.sin(direction) * distance;
      if (point == 0) {
        contour.moveTo(x, y);
      } else {
        contour.lineTo(x, y);
      }
    }
    canvas.drawPath(contour..close(), paint);
    canvas.drawCircle(axle, radius * 0.31, paint);
  }

  @override
  bool shouldRepaint(_Mechanism oldDelegate) =>
      turn != oldDelegate.turn ||
      accent != oldDelegate.accent ||
      wrenchColor != oldDelegate.wrenchColor;
}
