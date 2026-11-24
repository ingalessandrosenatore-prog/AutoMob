import 'package:automob_backoffice_mech/features/workshop/domain/entities/workshop_catalog.dart';
import 'package:automob_backoffice_mech/features/workshop/domain/entities/workshop_maintenance.dart';
import 'package:automob_backoffice_mech/features/workshop/domain/usecases/compute_workshop_maintenance.dart';
import 'package:automob_work_log/maintenance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'componenti diversi ripartono solo dal proprio intervento, con limite annuale',
    () {
      final groups = computeWorkshopMaintenance(
        _vehicle(
          components: [
            VehicleComponentMaintenance(
              partId: 15,
              intervalKm: 15000,
              intervalYears: 1,
              lastServiceKm: 39000,
              lastServiceDate: DateTime(2025, 11, 30),
            ),
            const VehicleComponentMaintenance(
              partId: 16,
              intervalKm: 15000,
              lastServiceKm: 40000,
            ),
            const VehicleComponentMaintenance(
              partId: 20,
              intervalKm: 40000,
              lastServiceKm: 40000,
            ),
            const VehicleComponentMaintenance(
              partId: 21,
              intervalKm: 40000,
              lastServiceKm: 0,
            ),
            const VehicleComponentMaintenance(partId: 26, intervalKm: 100000),
            const VehicleComponentMaintenance(
              partId: 201,
              intervalKm: 80000,
              lastServiceKm: 10000,
            ),
            const VehicleComponentMaintenance(
              partId: 202,
              intervalKm: 80000,
              lastServiceKm: 0,
            ),
            const VehicleComponentMaintenance(
              partId: 7,
              intervalKm: 60000,
              lastServiceKm: 0,
            ),
          ],
        ),
        DateTime(2026, 11, 21),
      );
      final service = groups.singleWhere(
        (group) => group.type == VehicleMaintenanceGroup.service,
      );
      expect(service.components.first.percentage, lessThan(20));
      expect(service.components[1].percentage, 100);
      expect(service.components.last.label, 'Candele');
      final brakes = groups.singleWhere(
        (group) => group.type == VehicleMaintenanceGroup.brakes,
      );
      expect(brakes.components.first.label, 'Pastiglie');
      expect(brakes.components.first.percentage, 50);
      expect(brakes.pendingCount, 1);
      expect(brakes.components.last.percentage, isNull);
      final transmission = groups.singleWhere(
        (group) => group.type == VehicleMaintenanceGroup.gearbox,
      );
      expect(transmission.components.map((part) => part.label), [
        'Olio cambio',
        'Olio differenziale',
      ]);
      final tires = groups.singleWhere(
        (group) => group.type == VehicleMaintenanceGroup.tires,
      );
      expect(tires.components.map((part) => part.label), [
        'Pneumatici',
        'Inversione',
      ]);
      expect(tires.components.last.percentage, 50);
    },
  );

  test(
    'senza configurazione mantiene le scadenze precedenti e mostra lo storico assente',
    () {
      final groups = computeWorkshopMaintenance(
        _vehicle(),
        DateTime(2026, 11, 21),
      );
      expect(groups.map((group) => group.type), [
        VehicleMaintenanceGroup.service,
        VehicleMaintenanceGroup.distribution,
        VehicleMaintenanceGroup.tires,
      ]);
      expect(groups.first.components.single.percentage, 0);
      expect(groups[1].components.single.percentage, isNull);
      expect(groups.last.components.first.percentage, isNull);
    },
  );
}

WorkshopVehicle _vehicle({
  List<VehicleComponentMaintenance> components = const [],
}) => WorkshopVehicle(
  id: 'vehicle',
  plate: 'AB123CD',
  brand: 'Fiat',
  model: 'Panda',
  year: 2022,
  kmCurrent: 40000,
  tagliandoIntervalKm: 15000,
  lastTagliandoKm: 0,
  requiresMaintenance: false,
  componentMaintenance: components,
  tireRotationIntervalKm: 10000,
  lastServices: const {'pneumatici_inversione': WorkshopLastService(km: 35000)},
);
