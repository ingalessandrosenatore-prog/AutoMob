import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions/exception.dart';
import '../repositories/vehicle_repository.dart';

class RemoveVehicle {
  const RemoveVehicle(this._repository);

  final VehicleRepository _repository;

  Future<Either<Failure, void>> call({
    required String vehicleId,
    required String plate,
  }) => _repository.removeVehicle(vehicleId: vehicleId, plate: plate);
}
