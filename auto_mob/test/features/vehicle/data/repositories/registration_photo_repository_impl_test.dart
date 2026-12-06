import 'dart:io';

import 'package:auto_mob_v1/core/error/exceptions/exception.dart';
import 'package:auto_mob_v1/features/vehicle/data/datasources/registration_photo_data_source.dart';
import 'package:auto_mob_v1/features/vehicle/data/datasources/vehicle_draft_local_data_source.dart';
import 'package:auto_mob_v1/features/vehicle/data/repositories/registration_photo_repository_impl.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/prepare_registration_photo.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/save_cropped_vehicle_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRegistrationPhotoDataSource extends Mock
    implements RegistrationPhotoDataSource {}

class MockVehicleDraftLocalDataSource extends Mock
    implements VehicleDraftLocalDataSource {}

void main() {
  const photo = (path: 'vehicle.jpg', width: 4000, height: 3000);
  const crop = (left: 0.1, top: 0.2, right: 0.9, bottom: 0.8);
  late MockRegistrationPhotoDataSource source;
  late RegistrationPhotoRepositoryImpl repository;
  late MockVehicleDraftLocalDataSource local;

  setUpAll(() => registerFallbackValue(File('test')));

  setUp(() {
    source = MockRegistrationPhotoDataSource();
    local = MockVehicleDraftLocalDataSource();
    repository = RegistrationPhotoRepositoryImpl(source, local);
  });

  test('returns a unique normalized plate and the saved crop', () async {
    when(() => source.prepare(photo, crop)).thenAnswer(
      (_) async =>
          (path: 'crop.jpg', textLines: ['FIAT', 'ab 123 cd', 'AB123CD']),
    );

    final result = await PrepareRegistrationPhoto(repository)(photo, crop);
    expect(result.getRight().toNullable(), (
      path: 'crop.jpg',
      plate: 'AB123CD',
    ));
  });

  test(
    'preserves the photo and asks for manual entry with two candidates',
    () async {
      when(() => source.prepare(photo, crop)).thenAnswer(
        (_) async => (path: 'crop.jpg', textLines: ['AB 123 CD', 'EF 456 GH']),
      );

      final result = await PrepareRegistrationPhoto(repository)(photo, crop);
      expect(result.getRight().toNullable(), (path: 'crop.jpg', plate: null));
    },
  );

  test('scans the original when the crop missed the plate', () async {
    when(() => source.prepare(photo, crop)).thenAnswer(
      (_) async => (path: 'latest-crop.jpg', textLines: ['ALFA ROMEO']),
    );
    when(
      () => source.readOriginal(photo),
    ).thenAnswer((_) async => ['I ES 520 AR IT']);

    final result = await PrepareRegistrationPhoto(repository)(photo, crop);
    expect(result.getRight().toNullable(), (
      path: 'latest-crop.jpg',
      plate: 'ES520AR',
    ));
    verify(() => source.readOriginal(photo)).called(1);
  });

  test('editing saves the cropped photo with recognition disabled', () async {
    final directory = await Directory.systemTemp.createTemp();
    addTearDown(() => directory.delete(recursive: true));
    final cropFile = await File(
      '${directory.path}/crop.jpg',
    ).writeAsString('crop');
    when(
      () => source.prepare(photo, crop, recognizePlate: false),
    ).thenAnswer((_) async => (path: cropFile.path, textLines: <String>[]));
    when(() => local.saveFoto(any(), 'AB123CD')).thenAnswer((_) async {});
    when(() => local.getFotoPath('AB123CD')).thenReturn('saved.jpg');

    final result = await SaveCroppedVehiclePhoto(repository)(
      'AB123CD',
      photo,
      crop,
    );

    expect(result.toNullable(), 'saved.jpg');
    verify(() => local.saveFoto(any(), 'AB123CD')).called(1);
    verifyNever(() => source.readOriginal(photo));
    expect(await cropFile.exists(), isFalse);
  });

  test('reports an unreadable image as a storage failure', () async {
    when(() => source.prepare(photo, crop)).thenThrow(StateError('unreadable'));
    final result = await repository.prepare(photo, crop);
    expect(result.getLeft().toNullable(), isA<StorageFailure>());
  });
}
