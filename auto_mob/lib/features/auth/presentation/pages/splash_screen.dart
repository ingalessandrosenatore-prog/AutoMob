import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../widgets/splash_animation.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.onAnimationFinished,
    this.waiting = false,
    this.checkSession = true,
    this.playIntro = true,
    this.error,
    this.onRetry,
  });

  final VoidCallback? onAnimationFinished;
  final bool waiting;
  final bool checkSession;
  final bool playIntro;
  final String? error;
  final VoidCallback? onRetry;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.checkSession) {
        context.read<AuthBloc>().add(CheckSessionEvent());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: SplashAnimation(
                onFinished: widget.onAnimationFinished,
                play: widget.playIntro,
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 32,
              child: Center(
                child: switch (widget.error) {
                  final error? => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.textPrimary),
                      ),
                      TextButton(
                        onPressed: widget.onRetry,
                        child: const Text('Riprova'),
                      ),
                    ],
                  ),
                  _ when widget.waiting => SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.accent,
                    ),
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
