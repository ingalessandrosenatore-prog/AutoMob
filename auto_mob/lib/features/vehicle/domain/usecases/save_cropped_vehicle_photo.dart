import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions/exception.dart';
import '../entities/registration_photo.dart';
import '../repositories/registration_photo_repository.dart';

class SaveCroppedVehiclePhoto {
  const SaveCroppedVehiclePhoto(this._repository);

  final RegistrationPhotoRepository _repository;

  Future<Either<Failure, String>> call(
    String plate,
    RegistrationPhoto photo,
    VehiclePhotoCrop crop,
  ) => _repository.saveCroppedPhoto(plate, photo, crop);
}
