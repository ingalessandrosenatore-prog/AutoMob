import 'dart:io';

import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_draft.dart';
import '../../domain/entities/vehicle_maintenance_setting.dart';
import '../../domain/usecases/save_cropped_vehicle_photo.dart';
import '../../domain/usecases/update_vehicle_details.dart';
import 'vehicle_registration_state.dart';

class VehicleEditSession {
  const VehicleEditSession({
    required this.vehicle,
    required this.updateDetails,
    required this.savePhoto,
  });

  final Vehicle vehicle;
  final UpdateVehicleDetails updateDetails;
  final SaveCroppedVehiclePhoto savePhoto;

  VehicleRegistrationState get initialState {
    final photo = vehicle.fotoPath;
    return VehicleRegistrationState(
      currentStep: 0,
      draft: VehicleDraft(
        targa: vehicle.plate,
        marca: vehicle.brand,
        modello: vehicle.model,
        anno: vehicle.year,
        carburante: vehicle.fuel,
        cilindrata: vehicle.displacementCc,
        potenzaCv: vehicle.powerCv,
        kmAttuali: vehicle.kmCurrent,
        kmUltimoTagliando: vehicle.lastTagliandoKm,
        kmUltimaDistribuzione: vehicle.lastDistribuzioneKm,
        kmUltimoCambioGomme: vehicle.lastTireChangeKm,
        kmUltimaInversioneGomme: vehicle.lastTireRotationKm,
        prossimarevisione: vehicle.nextRevisionDate,
        intervalloUltimoTagliando: vehicle.tagliandoIntervalKm,
        intervalloUltimaDistribuzione: vehicle.distribuzioneIntervalKm,
        intervalloCambioGomme: vehicle.tireChangeIntervalKm,
        intervalloInversioneGomme: vehicle.tireRotationIntervalKm,
        brakeInspectionDate: vehicle.brakeInspectionDate,
        maintenanceSettings: [
          for (final field in VehicleMaintenanceField.values)
            if (vehicle.componentMaintenance
                    .where(
                      (component) => field.partIds.contains(component.partId),
                    )
                    .firstOrNull
                case final component?)
              VehicleMaintenanceSetting(
                field: field,
                intervalKm: component.intervalKm,
                intervalYears: component.intervalYears,
                lastKm: component.lastServiceKm,
                lastDate: component.lastServiceDate,
              ),
        ],
        datiInModifica: true,
        fotoFile: photo == null || photo.isEmpty ? null : File(photo),
      ),
    );
  }
}
