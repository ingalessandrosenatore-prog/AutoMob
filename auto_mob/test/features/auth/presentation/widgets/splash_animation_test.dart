import 'package:auto_mob_v1/features/auth/presentation/widgets/splash_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  Future<void> pumpSplash(
    WidgetTester tester, {
    required bool reduceMotion,
    required VoidCallback onFinished,
  }) async {
    await tester.runAsync(() => AssetLottie(SplashAnimation.asset).load());
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Center(child: SplashAnimation(onFinished: onFinished)),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('releases startup after playing the bundled Lottie once', (
    tester,
  ) async {
    var finishes = 0;
    await pumpSplash(tester, reduceMotion: false, onFinished: () => finishes++);

    await tester.pump(const Duration(seconds: 2));
    expect(finishes, 0);
    await tester.pump(const Duration(seconds: 2));
    expect(finishes, 1);
    await tester.pump(const Duration(seconds: 4));
    expect(finishes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the last frame immediately with reduced motion', (
    tester,
  ) async {
    var finishes = 0;
    await pumpSplash(tester, reduceMotion: true, onFinished: () => finishes++);
    expect(finishes, 1);
    expect(tester.takeException(), isNull);
  });
}
