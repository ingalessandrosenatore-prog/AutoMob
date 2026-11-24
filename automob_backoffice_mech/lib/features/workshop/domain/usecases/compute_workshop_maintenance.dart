import 'package:automob_work_log/maintenance.dart';

import '../entities/workshop_catalog.dart';
import '../entities/workshop_maintenance.dart';

List<WorkshopMaintenanceGroup> computeWorkshopMaintenance(
  WorkshopVehicle vehicle,
  DateTime now,
) {
  final configured = computeComponentMaintenance(
    components: vehicle.componentMaintenance,
    currentKm: vehicle.kmCurrent,
    now: now,
  );
  final groups = {
    for (final entry in configured.entries)
      entry.key: List<MaintenanceComponentKpi>.of(entry.value),
  };

  void legacyGroup(
    VehicleMaintenanceGroup type,
    String workType,
    String label,
    int? intervalKm,
    int? legacyKm,
  ) {
    if (groups.containsKey(type)) return;
    final last = vehicle.lastServices[workType];
    groups[type] = [
      computePartMaintenance(
        VehicleComponentMaintenance(
          partId: 0,
          intervalKm: intervalKm,
          lastServiceKm: last?.km ?? legacyKm,
          lastServiceDate: last?.date,
        ),
        label,
        vehicle.kmCurrent,
        now,
      ),
    ];
  }

  legacyGroup(
    VehicleMaintenanceGroup.service,
    'tagliando',
    'Tagliando',
    vehicle.tagliandoIntervalKm,
    vehicle.lastTagliandoKm,
  );
  legacyGroup(
    VehicleMaintenanceGroup.distribution,
    'distribuzione',
    'Distribuzione',
    vehicle.distributionIntervalKm ?? 100000,
    vehicle.lastDistributionKm,
  );
  legacyGroup(
    VehicleMaintenanceGroup.tires,
    'pneumatici_cambio',
    'Pneumatici',
    vehicle.tireChangeIntervalKm ?? 40000,
    null,
  );

  final rotation = vehicle.lastServices['pneumatici_inversione'];
  groups[VehicleMaintenanceGroup.tires]!.add(
    computePartMaintenance(
      VehicleComponentMaintenance(
        partId: 0,
        intervalKm: vehicle.tireRotationIntervalKm ?? 15000,
        lastServiceKm: rotation?.km,
        lastServiceDate: rotation?.date,
      ),
      'Inversione',
      vehicle.kmCurrent,
      now,
    ),
  );

  return List.unmodifiable([
    for (final type in [
      VehicleMaintenanceGroup.service,
      VehicleMaintenanceGroup.distribution,
      VehicleMaintenanceGroup.brakes,
      VehicleMaintenanceGroup.gearbox,
      VehicleMaintenanceGroup.lpg,
      VehicleMaintenanceGroup.cng,
      VehicleMaintenanceGroup.tires,
    ])
      if (groups[type] case final components?)
        WorkshopMaintenanceGroup(
          type: type,
          components: List.unmodifiable(components),
        ),
  ]);
}
