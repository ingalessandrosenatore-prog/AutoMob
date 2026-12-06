import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions/exception.dart';
import '../entities/registration_photo.dart';

abstract interface class RegistrationPhotoRepository {
  Future<Either<Failure, RegistrationPhoto?>> pick(
    RegistrationPhotoSource source,
  );

  Future<Either<Failure, PreparedRegistrationPhoto>> prepare(
    RegistrationPhoto photo,
    VehiclePhotoCrop crop,
  );
  Future<List<String>> readOriginal(RegistrationPhoto photo);
  Future<Either<Failure, String>> saveCroppedPhoto(
    String plate,
    RegistrationPhoto photo,
    VehiclePhotoCrop crop,
  );
}
