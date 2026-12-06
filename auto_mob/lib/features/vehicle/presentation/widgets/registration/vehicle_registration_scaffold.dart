import 'dart:math' as math;

import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';

import '../../../../../core/config/performance_flags.dart';
import '../../../../../core/widgets/app_bar/am_wizard_app_bar.dart';

class VehicleRegistrationScaffold extends StatelessWidget {
  const VehicleRegistrationScaffold({
    required this.header,
    required this.footer,
    required this.bodyBuilder,
    super.key,
  });

  final AmWizardAppBar header;
  final Widget? footer;
  final Widget Function(EdgeInsets viewportPadding) bodyBuilder;

  static const footerButtonHeight = 34.0;
  static const footerTopPadding = 10.0;

  static double footerBottomPadding(BuildContext context) =>
      math.max(14.0, MediaQuery.viewPaddingOf(context).bottom + 6);

  @override
  Widget build(BuildContext context) {
    final background = AmThemeColors.of(context).background;
    final headerExtent =
        MediaQuery.paddingOf(context).top + AmWizardAppBar.heightWithBottom;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final footerExtent = footer == null
        ? 0.0
        : footerTopPadding + footerButtonHeight + footerBottomPadding(context);
    // The footer floats in a fixed position, so only its visible portion
    // overlaps the scrolling viewport once the keyboard opens.
    final footerOverlap = math.max(0.0, footerExtent - keyboardHeight);

    return Scaffold(
      backgroundColor: background,
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(AmWizardAppBar.heightWithBottom),
        child: SafeArea(bottom: false, child: header),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              bottom: keyboardHeight,
              child: SmartEdge(
                blur: kHeavyEffects,
                opacity: 0.96,
                fallbackTint: background,
                edges: [
                  _edge(EdgeType.topEdge, headerExtent + 8, background),
                  if (footerOverlap > 0)
                    _edge(
                      EdgeType.bottomEdge,
                      (footerOverlap + 16) * 0.7,
                      background,
                    ),
                ],
                child: bodyBuilder(
                  EdgeInsets.only(top: headerExtent, bottom: footerOverlap),
                ),
              ),
            ),
            if (footer case final actions?)
              Positioned(left: 0, right: 0, bottom: 0, child: actions),
          ],
        ),
      ),
    );
  }

  static EdgeBlur _edge(EdgeType type, double size, Color tint) => EdgeBlur(
    type: type,
    size: size,
    tintColor: tint,
    sigma: 5,
    controlPoints: [
      ControlPoint(position: 0.5, type: ControlPointType.visible),
      ControlPoint(position: 1, type: ControlPointType.transparent),
    ],
  );
}
