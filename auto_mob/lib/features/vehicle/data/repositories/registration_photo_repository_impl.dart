import 'dart:io';

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions/exception.dart';
import '../../domain/entities/registration_photo.dart';
import '../../domain/repositories/registration_photo_repository.dart';
import '../datasources/registration_photo_data_source.dart';
import '../datasources/vehicle_draft_local_data_source.dart';

class RegistrationPhotoRepositoryImpl implements RegistrationPhotoRepository {
  const RegistrationPhotoRepositoryImpl(this._source, this._local);

  final RegistrationPhotoDataSource _source;
  final VehicleDraftLocalDataSource _local;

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
  @override
  Future<Either<Failure, String>> saveCroppedPhoto(
    String plate,
    RegistrationPhoto photo,
    VehiclePhotoCrop crop,
  ) async {
    File? staging;
    try {
      final result = await _source.prepare(photo, crop, recognizePlate: false);
      staging = File(result.path);
      await _local.saveFoto(staging, plate);
      return Right(_local.getFotoPath(plate));
    } catch (_) {
      return const Left(StorageFailure());
    } finally {
      try {
        await staging?.delete();
      } on FileSystemException {
        // The committed photo remains independent of the temporary source.
      }
    }
  }
}
