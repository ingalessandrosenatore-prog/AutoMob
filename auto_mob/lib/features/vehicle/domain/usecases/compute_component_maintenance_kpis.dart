import '../../../../core/types/enum_pop_up.dart';
import '../entities/maintenance_kpi.dart';
import '../entities/vehicle.dart';
import 'package:automob_work_log/maintenance.dart';

List<MaintenanceKpi> computeComponentMaintenanceKpis(
  Vehicle vehicle,
  DateTime now,
) {
  final groups = computeComponentMaintenance(
    components: vehicle.componentMaintenance,
    currentKm: vehicle.kmCurrent,
    now: now,
  );
  return [
    for (final entry in groups.entries)
      MaintenanceKpi(
        type: switch (entry.key) {
          VehicleMaintenanceGroup.service => EnumPopUp.aggiornaTagliando,
          VehicleMaintenanceGroup.distribution =>
            EnumPopUp.aggiornaDistribuzione,
          VehicleMaintenanceGroup.tires => EnumPopUp.aggiornaCambioGomme,
          _ => EnumPopUp.altro,
        },
        group: entry.key,
        remainingKm: minimumMaintenanceKm(entry.value) ?? 0,
        percentage: meanMaintenancePercentage(entry.value),
        components: List.unmodifiable(entry.value),
        lastInspectionDate: entry.key == VehicleMaintenanceGroup.brakes
            ? vehicle.brakeInspectionDate
            : null,
      ),
  ];
}
