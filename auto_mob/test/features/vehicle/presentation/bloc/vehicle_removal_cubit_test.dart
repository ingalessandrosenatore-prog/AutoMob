import 'dart:async';

import 'package:auto_mob_v1/core/error/exceptions/exception.dart';
import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/remove_vehicle.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/bloc/vehicle_removal_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockRemoveVehicle extends Mock implements RemoveVehicle {}

void main() {
  test(
    'runs removal only on confirmation and ignores duplicate taps',
    () async {
      final remove = MockRemoveVehicle();
      final vehicle = Vehicle.placeholder();
      final request = Completer<Either<Failure, void>>();
      when(
        () => remove(vehicleId: vehicle.id, plate: vehicle.plate),
      ).thenAnswer((_) => request.future);
      final cubit = VehicleRemovalCubit(remove, vehicle);
      addTearDown(cubit.close);
      verifyZeroInteractions(remove);

      final confirmation = cubit.confirm();
      await cubit.confirm();
      expect(cubit.state, isA<VehicleRemovalLoading>());
      request.complete(const Right(null));
      await confirmation;

      expect(cubit.state, isA<VehicleRemovalDone>());
      verify(
        () => remove(vehicleId: vehicle.id, plate: vehicle.plate),
      ).called(1);
    },
  );
}
