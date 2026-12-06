import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import 'vehicle_registration_scaffold.dart';

class VehicleRegistrationFooter extends StatelessWidget {
  const VehicleRegistrationFooter({
    required this.showBack,
    required this.label,
    required this.loading,
    required this.onBack,
    required this.onContinue,
    super.key,
  });

  final bool showBack;
  final String label;
  final bool loading;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    const height = VehicleRegistrationScaffold.footerButtonHeight;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        VehicleRegistrationScaffold.footerTopPadding,
        20,
        VehicleRegistrationScaffold.footerBottomPadding(context),
      ),
      child: SizedBox(
        height: height,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (showBack)
              AmIconButton(
                width: height,
                height: height,
                radius: height / 2,
                backgroundColor: colors.surface,
                borderColor: Colors.white.withValues(alpha: 0.22),
                borderWidth: 0.8,
                showShadow: true,
                shadowColor: colors.shadow.withValues(alpha: 0.18),
                shadowBlurRadius: 8,
                shadowOffset: const Offset(0, 3),
                iconColor: colors.accent,
                icon: HugeIcons.strokeRoundedArrowRight01,
                iconTurns: 0.5,
                iconSize: 20,
                strokeWidth: 2.2,
                tooltip: 'Indietro',
                onPressed: onBack,
              )
            else
              const SizedBox.shrink(),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: AmMainFab(
                    key: ValueKey(label),
                    label: label,
                    height: height,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    color: colors.accent,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    trailingIcon: HugeIcons.strokeRoundedArrowRight01,
                    iconSize: 15,
                    isLoading: loading,
                    onPressed: onContinue,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
