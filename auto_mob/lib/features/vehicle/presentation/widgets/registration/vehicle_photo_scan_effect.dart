import 'dart:math' as math;

import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';

class VehiclePhotoScanEffect extends StatefulWidget {
  const VehiclePhotoScanEffect({super.key});

  @override
  State<VehiclePhotoScanEffect> createState() => _VehiclePhotoScanEffectState();
}

class _VehiclePhotoScanEffectState extends State<VehiclePhotoScanEffect>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation
        ..stop()
        ..value = 0.25;
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ScanDots(_animation, colors.accent),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _ScanDots extends CustomPainter {
  _ScanDots(this.animation, this.accent) : super(repaint: animation);

  final Animation<double> animation;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(Colors.black.withValues(alpha: 0.27), BlendMode.srcOver);
    final phase = animation.value * 2 * math.pi;
    final paint = Paint();
    const spacing = 11.0;

    // One phase drives displacement and brightness so the crest moves as a wave.
    for (var y = spacing / 2; y < size.height; y += spacing) {
      for (var x = spacing / 2; x < size.width; x += spacing) {
        final wave = math.sin(x * 0.043 + y * 0.065 - phase);
        final intensity = (wave + 1) / 2;
        paint.color = Color.lerp(
          accent,
          Colors.white,
          intensity * 0.7,
        )!.withValues(alpha: 0.32 + intensity * 0.53);
        canvas.drawCircle(Offset(x, y + wave * 2.4), 0.85 + intensity, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_ScanDots oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.animation != animation;
}
