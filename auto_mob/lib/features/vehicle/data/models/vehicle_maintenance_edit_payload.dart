import '../../domain/entities/vehicle_maintenance_edit.dart';

Map<String, Object?> vehicleMaintenanceEditPayload(
  Map<String, Object?> details,
  VehicleMaintenanceEdit edit,
) {
  final draft = edit.updated;
  return {
    'vehicle': {
      ...details,
      'km_current': draft.kmAttuali,
      'scadenza_revision_date': _date(draft.prossimarevisione),
      'brake_inspection_date': _date(draft.brakeInspectionDate),
      'tagliando_interval_km': draft.intervalloUltimoTagliando,
      'distribution_intervall_km': draft.intervalloUltimaDistribuzione,
      'tire_change_interval_km': draft.intervalloCambioGomme,
      'tire_rotation_interval_km': draft.intervalloInversioneGomme,
    },
    'work_mileage': [
      for (final work in edit.mileageCorrections)
        {'type': work.type, 'previous_km': work.previousKm, 'km': work.km},
    ],
    'components': [
      for (final change in edit.components)
        for (final partId in change.setting.field.partIds)
          {
            'part_id': partId,
            'work_type': change.setting.field.group.workType,
            'interval_km': change.setting.intervalKm,
            'interval_years': change.setting.intervalYears,
            'initial_km': change.setting.lastKm,
            'initial_date': _date(change.setting.lastDate),
            'replace_km': change.replaceKm,
            'replace_date': change.replaceDate,
            'replace_interval_km': change.replaceIntervalKm,
            'replace_interval_years': change.replaceIntervalYears,
          },
    ],
  };
}

String? _date(DateTime? date) => date?.toIso8601String().split('T').first;
