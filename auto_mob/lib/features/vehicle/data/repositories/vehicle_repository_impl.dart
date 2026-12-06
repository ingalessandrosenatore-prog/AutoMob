import 'dart:io';

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions/exception.dart';
import '../../../../core/error/exceptions/exceptions.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_details.dart';
import '../../domain/entities/vehicle_maintenance_edit.dart';
import '../../domain/entities/vehicle_draft.dart';
import '../../domain/entities/vehicle_save_outcome.dart';
import '../../domain/entities/mechanic_summary.dart';
import '../../domain/entities/fuel_expense_draft.dart';
import '../../domain/repositories/vehicle_repository.dart';
import '../datasources/vehicle_draft_local_data_source.dart';
import '../datasources/vehicle_remote_data_source.dart';
import '../models/vehicle_draft_model.dart';

class VehicleRepositoryImpl implements VehicleRepository {
  final VehicleDraftLocalDataSource localDataSource;
  final VehicleRemoteDataSource remoteDataSource;

  VehicleRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<Either<Failure, void>> updateDetails({
    required String vehicleId,
    required VehicleDetails details,
    VehicleMaintenanceEdit? maintenance,
  }) => _mutate(
    () => remoteDataSource.updateDetails(
      vehicleId: vehicleId,
      details: details,
      maintenance: maintenance,
    ),
  );

  @override
  Future<Either<Failure, void>> removeVehicle({
    required String vehicleId,
    required String plate,
  }) async {
    final result = await _mutate(
      () => remoteDataSource.removeVehicle(vehicleId: vehicleId),
    );
    if (result.isRight()) {
      try {
        await localDataSource.removeFoto(plate);
      } catch (_) {
        // Remote removal succeeded. Local cleanup is best effort.
      }
    }
    return result;
  }

  Future<Either<Failure, void>> _mutate(
    Future<void> Function() operation,
  ) async {
    try {
      await operation();
      return const Right(null);
    } on NetworkException {
      return const Left(NetworkFailure());
    } on VehicleDataSourceException catch (error) {
      return Left(switch (error.code) {
        '40001' => BusinessRuleFailure(error.message),
        '22023' => ValidationFailure(error.message),
        _ => const ServerFailure(),
      });
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, void>> saveDraftStep(VehicleDraft draft) async {
    try {
      final model = VehicleDraftModel.fromDraft(draft);
      await localDataSource.saveDraft(model);
      return const Right(null);
    } on CacheException {
      return const Left(StorageFailure());
    }
  }

  @override
  Future<Either<Failure, MechanicSummary>> connectMechanic({
    required String vehicleId,
    required String mechanicCode,
  }) async {
    try {
      final mechanic = await remoteDataSource.connectMechanic(
        vehicleId: vehicleId,
        mechanicCode: mechanicCode,
      );
      return Right(mechanic);
    } on VehicleDataSourceException catch (error) {
      return switch (error.code) {
        'mechanic_not_found' => const Left(
          ValidationFailure(
            'Codice meccanico non valido o officina non attiva.',
          ),
        ),
        '23505' => const Left(
          DuplicateFailure('Questo meccanico e gia collegato al veicolo.'),
        ),
        '42501' => const Left(PermissionFailure()),
        '54000' => const Left(
          ValidationFailure('Troppe verifiche. Riprova tra cinque minuti.'),
        ),
        _ => const Left(ServerFailure()),
      };
    } on NetworkException {
      return const Left(NetworkFailure());
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, void>> disconnectMechanic({
    required String vehicleId,
    required String mechanicId,
  }) async {
    try {
      await remoteDataSource.disconnectMechanic(
        vehicleId: vehicleId,
        mechanicId: mechanicId,
      );
      return const Right(null);
    } on VehicleDataSourceException catch (error) {
      return error.code == '42501'
          ? const Left(PermissionFailure())
          : const Left(ServerFailure());
    } on NetworkException {
      return const Left(NetworkFailure());
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, VehicleDraft?>> loadDraft() async {
    try {
      return Right(await localDataSource.loadDraft());
    } on CacheException {
      return const Left(StorageFailure());
    }
  }

  @override
  Future<Either<Failure, void>> clearDraft() async {
    try {
      await localDataSource.clearDraft();
      return const Right(null);
    } on CacheException {
      return const Left(StorageFailure());
    }
  }

  @override
  Future<Either<Failure, VehicleSaveOutcome>> saveVehicle(
    VehicleDraft draft,
  ) async {
    try {
      final vehicleId = await remoteDataSource.saveVehicle(draft);

      var photoSaved = true;
      if (draft.fotoFile != null && draft.targa!.isNotEmpty) {
        try {
          await localDataSource.saveFoto(draft.fotoFile!, draft.targa!);
        } on CacheException {
          // Il record remoto è già stato creato: non restituiamo un errore che
          // indurrebbe il BLoC a rilanciare l'RPC e creare un duplicato.
          photoSaved = false;
        }
      }
      return Right(
        VehicleSaveOutcome(vehicleId: vehicleId, photoSaved: photoSaved),
      );
    } on VehicleDataSourceException {
      return const Left(ServerFailure());
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, int>> updateKm({
    required String vehicleId,
    required int newKm,
  }) async {
    try {
      final kmSalvati = await remoteDataSource.updateKm(
        vehicleId: vehicleId,
        newKm: newKm,
      );
      return Right(kmSalvati);
    } on VehicleDataSourceException {
      return const Left(ServerFailure());
    } on NetworkException {
      return const Left(NetworkFailure());
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, String>> addFuelExpense({
    required String vehicleId,
    required FuelExpenseDraft expense,
  }) async {
    try {
      return Right(
        await remoteDataSource.addFuelExpense(
          vehicleId: vehicleId,
          expense: expense,
        ),
      );
    } on VehicleDataSourceException catch (error) {
      if (error.code == '23514' || error.code == '22003') {
        return const Left(
          ValidationFailure('Costo e litri devono essere maggiori di zero.'),
        );
      }
      return const Left(ServerFailure());
    } on NetworkException {
      return const Left(NetworkFailure());
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, DateTime>> updateRevisionDate({
    required String vehicleId,
    required DateTime nextRevisionDate,
  }) async {
    try {
      final savedDate = await remoteDataSource.updateRevisionDate(
        vehicleId: vehicleId,
        nextRevisionDate: nextRevisionDate,
      );
      return Right(savedDate);
    } on VehicleDataSourceException catch (error) {
      final message = error.code == null
          ? error.message
          : '${error.message}\nCodice: ${error.code}';
      return Left(RemoteFailure(message, code: error.code));
    } on NetworkException {
      return const Left(NetworkFailure());
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, void>> updateVehiclePhoto({
    required String targa,
    required File foto,
  }) async {
    try {
      await localDataSource.saveFoto(foto, targa);
      return const Right(null);
    } on CacheException {
      return const Left(StorageFailure());
    }
  }

  @override
  Future<Either<Failure, List<Vehicle>>> getVehicles() async {
    try {
      final vehicles = await remoteDataSource.getVehicles();
      final vehiclesWithFoto = vehicles.map((v) {
        final path = localDataSource.getFotoPath(v.plate);
        return v.copyWith(fotoPath: path);
      }).toList();
      return Right(vehiclesWithFoto);
    } on VehicleDataSourceException {
      return const Left(ServerFailure());
    } on NetworkException {
      return const Left(NetworkFailure());
    }
  }
}
