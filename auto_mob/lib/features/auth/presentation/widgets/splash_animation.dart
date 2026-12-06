import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class SplashAnimation extends StatefulWidget {
  const SplashAnimation({super.key, this.onFinished, this.play = true});

  static const asset = 'lib/assets/animations/automob_splash_lottie.json';

  final VoidCallback? onFinished;
  final bool play;

  @override
  State<SplashAnimation> createState() => _SplashAnimationState();
}

class _SplashAnimationState extends State<SplashAnimation>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);
  bool _finished = false;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _finishAfterFrame();
  }

  void _finishAfterFrame() {
    if (_finished) return;
    _finished = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFinished?.call();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground =
        theme.extension<AmThemeColors>()?.textPrimary ??
        theme.colorScheme.onSurface;
    final reduceMotion =
        !widget.play || MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'AutoMob',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SizedBox(
            width: 340,
            child: Lottie.asset(
              SplashAnimation.asset,
              controller: _controller,
              repeat: false,
              fit: BoxFit.contain,
              delegates: theme.brightness == Brightness.dark
                  ? LottieDelegates(
                      values: [
                        for (final layer in [
                          'AutoMob letter 1',
                          'AutoMob letter 2',
                          'AutoMob letter 3',
                          'AutoMob letter 4',
                          'Silhouette nera',
                        ])
                          ValueDelegate.color([layer, '**'], value: foreground),
                        for (final layer in ['Cofano animata', 'Tetto animata'])
                          ValueDelegate.strokeColor([
                            layer,
                            '**',
                          ], value: foreground),
                      ],
                    )
                  : null,
              onLoaded: (composition) {
                _controller.duration = composition.duration;
                if (reduceMotion) {
                  _controller.value = 1;
                } else {
                  _controller.forward();
                }
              },
              errorBuilder: (context, error, stackTrace) {
                _finishAfterFrame();
                return Center(
                  child: Text(
                    'AutoMob',
                    style: TextStyle(
                      color: foreground,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
