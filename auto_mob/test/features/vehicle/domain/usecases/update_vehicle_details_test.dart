import 'package:auto_mob_v1/core/error/exceptions/exception.dart';
import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle_details.dart';
import 'package:auto_mob_v1/features/vehicle/domain/repositories/vehicle_repository.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/update_vehicle_details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockVehicleRepository extends Mock implements VehicleRepository {}

void main() {
  test(
    'updates existing details and accepts unknown power or displacement',
    () async {
      final repository = MockVehicleRepository();
      const VehicleDetails details = (
        brand: 'Fiat',
        model: '500e',
        year: 2022,
        fuel: 'Elettrico',
        displacementCc: null,
        powerCv: null,
      );
      when(
        () => repository.updateDetails(vehicleId: 'existing', details: details),
      ).thenAnswer((_) async => const Right(null));

      expect(
        (await UpdateVehicleDetails(repository)('existing', details)).isRight(),
        isTrue,
      );
      verify(
        () => repository.updateDetails(vehicleId: 'existing', details: details),
      ).called(1);
    },
  );

  test('does not send invalid data to the repository', () async {
    final repository = MockVehicleRepository();
    final result = await UpdateVehicleDetails(repository)('existing', (
      brand: 'Fiat',
      model: '500',
      year: 2021,
      fuel: 'Benzina',
      displacementCc: 0,
      powerCv: null,
    ));

    expect(result.getLeft().toNullable(), isA<ValidationFailure>());
    verifyZeroInteractions(repository);
  });
}
