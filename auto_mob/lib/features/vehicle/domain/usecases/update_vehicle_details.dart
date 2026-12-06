import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions/exception.dart';
import '../entities/vehicle_details.dart';
import '../entities/vehicle_maintenance_edit.dart';
import '../repositories/vehicle_repository.dart';

class UpdateVehicleDetails {
  const UpdateVehicleDetails(this._repository);

  final VehicleRepository _repository;

  Future<Either<Failure, void>> call(
    String vehicleId,
    VehicleDetails details, {
    VehicleMaintenanceEdit? maintenance,
  }) {
    if (details.brand.trim().isEmpty ||
        details.model.trim().isEmpty ||
        details.fuel.trim().isEmpty ||
        details.year < 1900 ||
        details.year > 2100 ||
        (details.displacementCc ?? 1) <= 0 ||
        (details.powerCv ?? 1) <= 0) {
      return Future.value(
        const Left(ValidationFailure('Controlla i dati del veicolo.')),
      );
    }
    if (maintenance != null) {
      final km = maintenance.updated.kmAttuali;
      if (km == null ||
          km < (maintenance.original.kmAttuali ?? 0) ||
          maintenance.mileageCorrections.any(
            (work) => work.km < 0 || work.km > km,
          )) {
        return Future.value(
          const Left(
            ValidationFailure(
              'Controlla i chilometri attuali e quelli degli ultimi lavori.',
            ),
          ),
        );
      }
    }
    return _repository.updateDetails(
      vehicleId: vehicleId,
      details: details,
      maintenance: maintenance,
    );
  }
}
