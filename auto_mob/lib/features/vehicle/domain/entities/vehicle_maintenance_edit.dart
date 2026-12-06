import 'maintenance_defaults.dart';
import 'vehicle_draft.dart';
import 'vehicle_maintenance_setting.dart';

typedef WorkMileageCorrection = ({String type, int? previousKm, int km});
typedef ComponentMaintenanceEdit = ({
  VehicleMaintenanceSetting setting,
  bool replaceKm,
  bool replaceDate,
  bool replaceIntervalKm,
  bool replaceIntervalYears,
});

class VehicleMaintenanceEdit {
  VehicleMaintenanceEdit({required this.original, required this.updated});

  final VehicleDraft original;
  final VehicleDraft updated;

  List<WorkMileageCorrection> get mileageCorrections => [
    for (final (type, previousKm, km) in [
      ('tagliando', original.kmUltimoTagliando, updated.kmUltimoTagliando),
      (
        'distribuzione',
        original.kmUltimaDistribuzione,
        updated.kmUltimaDistribuzione,
      ),
      (
        'pneumatici_cambio',
        original.kmUltimoCambioGomme,
        updated.kmUltimoCambioGomme,
      ),
      (
        'pneumatici_inversione',
        original.kmUltimaInversioneGomme,
        updated.kmUltimaInversioneGomme,
      ),
    ])
      if (km != null && previousKm != km)
        (type: type, previousKm: previousKm, km: km),
  ];

  List<ComponentMaintenanceEdit> get components {
    final previous = {
      for (final setting in original.maintenanceSettings)
        setting.field: setting,
    };
    return [
      for (final setting in updated.maintenanceSettings)
        (
          setting: setting,
          // The service fields share one mileage input. Preserve any individual
          // references unless that shared input was actually corrected.
          replaceKm: switch (setting.field) {
            VehicleMaintenanceField.oil ||
            VehicleMaintenanceField.air ||
            VehicleMaintenanceField.cabin ||
            VehicleMaintenanceField.fuel =>
              original.kmUltimoTagliando != updated.kmUltimoTagliando,
            VehicleMaintenanceField.distribution =>
              original.kmUltimaDistribuzione != updated.kmUltimaDistribuzione,
            VehicleMaintenanceField.tires =>
              original.kmUltimoCambioGomme != updated.kmUltimoCambioGomme,
            _ => previous[setting.field]?.lastKm != setting.lastKm,
          },
          replaceDate: previous[setting.field]?.lastDate != setting.lastDate,
          replaceIntervalKm:
              setting.intervalKm !=
              switch (setting.field) {
                VehicleMaintenanceField.distribution =>
                  original.intervalloUltimaDistribuzione ??
                      MaintenanceDefaults.distribuzioneIntervalKm,
                VehicleMaintenanceField.tires =>
                  original.intervalloCambioGomme ??
                      MaintenanceDefaults.tireChangeIntervalKm,
                VehicleMaintenanceField.oil =>
                  previous[setting.field]?.intervalKm ??
                      original.intervalloUltimoTagliando ??
                      setting.field.km,
                _ => previous[setting.field]?.intervalKm ?? setting.field.km,
              },
          replaceIntervalYears:
              setting.field.km == null &&
              setting.intervalYears !=
                  (previous[setting.field]?.intervalYears ??
                      setting.field.years),
        ),
    ];
  }
}
