import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions/exception.dart';
import '../../domain/entities/registration_photo.dart';
import '../../domain/repositories/registration_photo_repository.dart';
import '../datasources/registration_photo_data_source.dart';

class RegistrationPhotoRepositoryImpl implements RegistrationPhotoRepository {
  const RegistrationPhotoRepositoryImpl(this._source);

  final RegistrationPhotoDataSource _source;

  @override
  Future<Either<Failure, RegistrationPhoto?>> pick(
    RegistrationPhotoSource source,
  ) async {
    try {
      return Right(await _source.pick(source));
    } catch (_) {
      return const Left(
        ValidationFailure(
          'Impossibile aprire la foto. Riprova o inserisci la targa.',
        ),
      );
    }
  }

  @override
  Future<Either<Failure, PreparedRegistrationPhoto>> prepare(
    RegistrationPhoto photo,
    VehiclePhotoCrop crop,
  ) async {
    try {
      return Right(await _source.prepare(photo, crop));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }

  @override
  Future<List<String>> readOriginal(RegistrationPhoto photo) =>
      _source.readOriginal(photo);
}
