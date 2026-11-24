import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';

import 'mechanic_vehicle_card_work_models.dart';

class MechanicVehicleMaintenanceRows extends StatelessWidget {
  const MechanicVehicleMaintenanceRows({super.key, required this.groups});

  final List<MechanicMaintenanceGroupData> groups;

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, group) in groups.indexed) ...[
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : 12, bottom: 3),
            child: Text(
              group.title,
              style: TextStyle(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
          for (final component in group.components)
            _ComponentRow(component: component),
        ],
      ],
    );
  }
}

class _ComponentRow extends StatelessWidget {
  const _ComponentRow({required this.component});

  final MechanicMaintenanceComponentData component;

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    final alert = component.alertPercentage;
    final color = switch (alert) {
      null => colors.textSecondary,
      0 => colors.danger,
      final value when value < 20 => colors.accent,
      _ => colors.textPrimary,
    };
    final percentage = component.percentage;
    final label = switch (percentage) {
      null => '—',
      > 0 && < 1 => '<1%',
      _ => '${percentage.floor()}%',
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: alert == 0 ? color.withValues(alpha: .08) : null,
      ),
      child: Row(
        children: [
          Icon(
            alert == null || alert < 20
                ? Icons.warning_amber_rounded
                : Icons.check_rounded,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              component.name,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
