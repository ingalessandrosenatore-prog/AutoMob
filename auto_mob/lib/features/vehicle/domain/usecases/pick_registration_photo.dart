import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions/exception.dart';
import '../entities/registration_photo.dart';
import '../repositories/registration_photo_repository.dart';

class PickRegistrationPhoto {
  const PickRegistrationPhoto(this._repository);

  final RegistrationPhotoRepository _repository;

  Future<Either<Failure, RegistrationPhoto?>> call(
    RegistrationPhotoSource source,
  ) => _repository.pick(source);
}
