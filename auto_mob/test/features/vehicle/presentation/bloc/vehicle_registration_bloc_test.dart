import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle_details.dart';
import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle_maintenance_edit.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/update_vehicle_details.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/save_cropped_vehicle_photo.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/bloc/vehicle_edit_session.dart';

import '../../../../fixtures/fixtures.dart';
import 'package:auto_mob_v1/features/vehicle/domain/repositories/registration_photo_repository.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/pick_registration_photo.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/prepare_registration_photo.dart';
import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle_draft.dart';
import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle_lookup_result.dart';
import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle_save_outcome.dart';
import 'package:auto_mob_v1/features/vehicle/domain/failures/vehicle_lookup_failure.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/clear_vehicle_draft.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/load_vehicle_draft.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/lookup_mechanic_by_code.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/lookup_vehicle_by_plate.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/save_draft_step.dart';
import 'package:auto_mob_v1/features/vehicle/domain/usecases/save_vehicle.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/bloc/vehicle_registration_bloc.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/bloc/vehicle_registration_event.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/bloc/vehicle_registration_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockLookupVehicle extends Mock implements LookupVehicleByPlate {}

class MockLookupMechanic extends Mock implements LookupMechanicByCode {}

class MockSaveDraft extends Mock implements SaveDraftStep {}

class MockLoadDraft extends Mock implements LoadVehicleDraft {}

class MockClearDraft extends Mock implements ClearVehicleDraft {}

class MockSaveVehicle extends Mock implements SaveVehicle {}

class MockUpdateVehicleDetails extends Mock implements UpdateVehicleDetails {}

class MockRegistrationPhotoRepository extends Mock
    implements RegistrationPhotoRepository {}

void main() {
  final photoRepository = MockRegistrationPhotoRepository();
  late MockLookupVehicle lookupVehicle;
  late MockLookupMechanic lookupMechanic;
  late MockSaveDraft saveDraft;
  late MockLoadDraft loadDraft;
  late MockClearDraft clearDraft;
  late MockSaveVehicle saveVehicle;

  setUpAll(() {
    registerFallbackValue(const VehicleDraft());
    registerFallbackValue(
      VehicleMaintenanceEdit(
        original: const VehicleDraft(),
        updated: const VehicleDraft(),
      ),
    );
    const VehicleDetails details = (
      brand: 'Fiat',
      model: 'Panda',
      year: 2020,
      fuel: 'benzina',
      displacementCc: null,
      powerCv: null,
    );
    registerFallbackValue(details);
  });

  setUp(() {
    lookupVehicle = MockLookupVehicle();
    lookupMechanic = MockLookupMechanic();
    saveDraft = MockSaveDraft();
    loadDraft = MockLoadDraft();
    clearDraft = MockClearDraft();
    saveVehicle = MockSaveVehicle();
    when(() => saveDraft(any())).thenAnswer((_) async => const Right(null));
    when(() => loadDraft()).thenAnswer((_) async => const Right(null));
    when(() => clearDraft()).thenAnswer((_) async => const Right(null));
  });

  VehicleRegistrationBloc buildBloc({VehicleEditSession? editSession}) =>
      VehicleRegistrationBloc(
        lookupVehicleByPlate: lookupVehicle,
        lookupMechanicByCode: lookupMechanic,
        saveDraftStep: saveDraft,
        loadVehicleDraft: loadDraft,
        clearVehicleDraft: clearDraft,
        saveVehicle: saveVehicle,
        pickRegistrationPhoto: PickRegistrationPhoto(photoRepository),
        prepareRegistrationPhoto: PrepareRegistrationPhoto(photoRepository),
        editSession: editSession,
      );

  test(
    'edit keeps the changes local until the Lavori step saves the existing vehicle',
    () async {
      final update = MockUpdateVehicleDetails();
      final vehicle = vehicleFixture(id: 'existing');
      when(
        () => update('existing', any(), maintenance: any(named: 'maintenance')),
      ).thenAnswer((_) async => const Right(null));
      final bloc = buildBloc(
        editSession: VehicleEditSession(
          vehicle: vehicle,
          updateDetails: update,
          savePhoto: SaveCroppedVehiclePhoto(photoRepository),
        ),
      );
      addTearDown(bloc.close);
      expect(bloc.state.currentStep, 0);
      expect(bloc.state.draft.kmAttuali, vehicle.kmCurrent);

      final details = bloc.stream.firstWhere((s) => s.currentStep == 2);
      bloc.add(RegistrationPhotoContinued());
      await details;
      final works = bloc.stream.firstWhere((s) => s.currentStep == 4);
      bloc.add(
        VerifyStepSubmitted(
          targa: 'ZZ999ZZ',
          marca: 'Fiat',
          modello: 'Panda',
          anno: 2020,
          carburante: 'Benzina',
        ),
      );
      await works;
      expect(bloc.state.draft.targa, vehicle.plate);
      verifyZeroInteractions(update);

      final done = bloc.stream.firstWhere(
        (s) => s.status == RegistrationStatus.completed,
      );
      bloc.add(WorkLogStepSubmitted(kmAttuali: vehicle.kmCurrent + 100));
      await done;
      final maintenance =
          verify(
                () => update(
                  'existing',
                  any(),
                  maintenance: captureAny(named: 'maintenance'),
                ),
              ).captured.single
              as VehicleMaintenanceEdit;
      expect(maintenance.original.kmAttuali, vehicle.kmCurrent);
      expect(maintenance.updated.kmAttuali, vehicle.kmCurrent + 100);
      verifyZeroInteractions(saveVehicle);
      verifyNever(() => saveDraft(any()));
    },
  );

  const source = (path: 'full.jpg', width: 4000, height: 3000);
  const crop = (left: 0.1, top: 0.2, right: 0.9, bottom: 0.8);

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'il ritaglio propone la targa senza interrogare il servizio veicolo',
    setUp: () => when(() => photoRepository.prepare(source, crop)).thenAnswer(
      (_) async => const Right((path: 'crop.jpg', textLines: ['AB 123 CD'])),
    ),
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      photoStatus: RegistrationPhotoStatus.framing,
      sourcePhoto: source,
    ),
    act: (bloc) => bloc.add(RegistrationCropSaved(crop)),
    expect: () => [
      isA<VehicleRegistrationState>().having(
        (s) => s.photoStatus,
        'foto',
        RegistrationPhotoStatus.scanning,
      ),
      isA<VehicleRegistrationState>()
          .having((s) => s.photoStatus, 'foto', RegistrationPhotoStatus.confirm)
          .having((s) => s.detectedPlate, 'targa proposta', 'AB123CD')
          .having((s) => s.draft.fotoFile?.path, 'ritaglio', 'crop.jpg'),
    ],
    verify: (_) => verifyNever(() => lookupVehicle(any())),
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'con OCR vuoto conserva il ritaglio nuovo e avvisa prima dello step targa',
    setUp: () {
      when(() => photoRepository.prepare(source, crop)).thenAnswer(
        (_) async => const Right((path: 'latest.jpg', textLines: [])),
      );
      when(
        () => photoRepository.readOriginal(source),
      ).thenAnswer((_) async => []);
    },
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      photoStatus: RegistrationPhotoStatus.framing,
      sourcePhoto: source,
    ),
    act: (bloc) async {
      final result = bloc.stream.firstWhere((s) => s.showsPhotoDialog);
      bloc.add(RegistrationCropSaved(crop));
      await result;
      bloc.add(RegistrationPhotoContinued());
    },
    expect: () => [
      isA<VehicleRegistrationState>().having(
        (s) => s.photoStatus,
        'foto',
        RegistrationPhotoStatus.scanning,
      ),
      isA<VehicleRegistrationState>()
          .having(
            (s) => s.photoStatus,
            'foto',
            RegistrationPhotoStatus.unreadable,
          )
          .having((s) => s.currentStep, 'step foto', 0)
          .having((s) => s.draft.fotoFile?.path, 'ultima foto', 'latest.jpg'),
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step targa', 1)
          .having((s) => s.draft.fotoFile?.path, 'ultima foto', 'latest.jpg'),
    ],
    verify: (_) => verifyNever(() => lookupVehicle(any())),
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'il rifiuto della targa OCR apre lo step manuale senza effettuare la query',
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      photoStatus: RegistrationPhotoStatus.confirm,
      detectedPlate: 'AB123CD',
    ),
    act: (bloc) => bloc.add(RegistrationPhotoContinued()),
    expect: () => [
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step targa', 1)
          .having((s) => s.detectedPlate, 'targa proposta', isNull),
    ],
    verify: (_) => verifyNever(() => lookupVehicle(any())),
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'la conferma della targa OCR usa la ricerca esistente',
    setUp: () => when(
      () => lookupVehicle('AB123CD'),
    ).thenAnswer((_) async => const Left(InvalidPlateLookupFailure())),
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      photoStatus: RegistrationPhotoStatus.confirm,
      detectedPlate: 'AB123CD',
    ),
    act: (bloc) => bloc.add(RegistrationPhotoContinued(confirmPlate: true)),
    verify: (_) => verify(() => lookupVehicle('AB123CD')).called(1),
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'ripristina una bozza consumata direttamente al terzo step',
    setUp: () => when(() => loadDraft()).thenAnswer(
      (_) async => const Right(
        VehicleDraft(targa: 'AB123CD', lookupAttemptConsumed: true),
      ),
    ),
    build: buildBloc,
    act: (bloc) => bloc.add(RegistrationStarted()),
    expect: () => [
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 2)
          .having((s) => s.draft.lookupAttemptConsumed, 'consumed', true),
    ],
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'targa gia cercata apre Verifica senza ripetere la query',
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      currentStep: 1,
      lookupStatus: RegistrationLookupStatus.complete,
      draft: VehicleDraft(targa: 'AB123CD', lookupAttemptConsumed: true),
    ),
    act: (bloc) => bloc.add(PlateSubmitted(targa: 'AB123CD')),
    expect: () => [
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 2)
          .having(
            (s) => s.lookupStatus,
            'stato ricerca',
            RegistrationLookupStatus.idle,
          ),
    ],
    verify: (_) => verifyNever(() => lookupVehicle(any())),
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'targa non valida non consuma il tentativo e resta allo step targa',
    setUp: () => when(
      () => lookupVehicle('ABC'),
    ).thenAnswer((_) async => const Left(InvalidPlateLookupFailure())),
    build: buildBloc,
    seed: () => const VehicleRegistrationState(currentStep: 1),
    act: (bloc) => bloc.add(PlateSubmitted(targa: 'ABC')),
    expect: () => [
      isA<VehicleRegistrationState>().having(
        (s) => s.lookupStatus,
        'status',
        RegistrationLookupStatus.loading,
      ),
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 1)
          .having((s) => s.draft.lookupAttemptConsumed, 'consumed', false),
    ],
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'inserimento manuale salva la targa e apre Verifica senza chiamare API',
    build: buildBloc,
    seed: () => const VehicleRegistrationState(currentStep: 1),
    act: (bloc) => bloc.add(ManualPlateSubmitted(targa: 'ab 123 cd')),
    expect: () => [
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 2)
          .having((s) => s.draft.targa, 'targa', 'AB123CD')
          .having((s) => s.draft.datiInModifica, 'edit', true)
          .having((s) => s.draft.lookupId, 'lookup', isNull)
          .having(
            (s) => s.lookupStatus,
            'status',
            RegistrationLookupStatus.idle,
          ),
    ],
    verify: (_) {
      verifyNever(() => lookupVehicle(any()));
      verify(() => saveDraft(any())).called(1);
    },
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'una bozza manuale con targa riparte da Verifica',
    setUp: () => when(() => loadDraft()).thenAnswer(
      (_) async => const Right(
        VehicleDraft(targa: 'AB123CD', marca: 'Fiat', datiInModifica: true),
      ),
    ),
    build: buildBloc,
    act: (bloc) => bloc.add(RegistrationStarted()),
    expect: () => [
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 2)
          .having((s) => s.draft.marca, 'marca', 'Fiat'),
    ],
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'timeout è riprovabile e non consuma il tentativo',
    setUp: () => when(
      () => lookupVehicle('AB123CD'),
    ).thenAnswer((_) async => const Left(TimeoutLookupFailure())),
    build: buildBloc,
    seed: () => const VehicleRegistrationState(currentStep: 1),
    act: (bloc) => bloc.add(PlateSubmitted(targa: 'AB123CD')),
    expect: () => [
      isA<VehicleRegistrationState>(),
      isA<VehicleRegistrationState>()
          .having((s) => s.lookupFailure?.isRetryable, 'retryable', true)
          .having((s) => s.draft.lookupAttemptConsumed, 'consumed', false),
    ],
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'risposta parziale consuma il tentativo e apre il terzo step in edit',
    setUp: () => when(() => lookupVehicle('CC000CC')).thenAnswer(
      (_) async => const Right(
        VehicleLookupResult(
          lookupId: 'lookup-cc',
          quality: VehicleLookupQuality.partial,
          plate: 'CC000CC',
          marca: 'Fiat',
        ),
      ),
    ),
    build: buildBloc,
    seed: () => const VehicleRegistrationState(currentStep: 1),
    act: (bloc) => bloc.add(PlateSubmitted(targa: 'CC000CC')),
    expect: () => [
      isA<VehicleRegistrationState>(),
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 2)
          .having(
            (s) => s.lookupStatus,
            'status',
            RegistrationLookupStatus.partial,
          )
          .having((s) => s.draft.datiInModifica, 'edit', true)
          .having((s) => s.draft.lookupAttemptConsumed, 'consumed', true),
    ],
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'chiudere un errore abilita i dati manuali e azzera il popup',
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      currentStep: 2,
      lookupStatus: RegistrationLookupStatus.failure,
      lookupFailure: BadRequestLookupFailure(),
      draft: VehicleDraft(targa: 'ER400ER', lookupAttemptConsumed: true),
    ),
    act: (bloc) => bloc.add(LookupClosedWithManualEntry()),
    expect: () => [
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 2)
          .having((s) => s.lookupStatus, 'popup', RegistrationLookupStatus.idle)
          .having((s) => s.lookupFailure, 'errore', isNull)
          .having((s) => s.draft.datiInModifica, 'edit', true),
    ],
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'dopo la chiusura del popup il salvataggio manuale avanza senza riaprirlo',
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      currentStep: 2,
      lookupStatus: RegistrationLookupStatus.idle,
      draft: VehicleDraft(
        targa: 'AB123CD',
        lookupAttemptConsumed: true,
        datiInModifica: true,
      ),
    ),
    act: (bloc) => bloc.add(
      VerifyStepSubmitted(targa: 'AB123CD', marca: 'Fiat', modello: 'Panda'),
    ),
    expect: () => [
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 3)
          .having((s) => s.lookupStatus, 'popup', RegistrationLookupStatus.idle)
          .having((s) => s.lookupFailure, 'errore', isNull),
    ],
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'visualizzare i dati parziali azzera il popup senza cambiare step',
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      currentStep: 2,
      lookupStatus: RegistrationLookupStatus.partial,
      draft: VehicleDraft(targa: 'CC000CC', datiInModifica: true),
    ),
    act: (bloc) => bloc.add(LookupDialogAcknowledged()),
    expect: () => [
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 2)
          .having(
            (s) => s.lookupStatus,
            'popup',
            RegistrationLookupStatus.idle,
          ),
    ],
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'continuare senza meccanico azzera errore e popup precedenti',
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      mechanicStatus: MechanicLookupStatus.notFound,
      message: 'Codice meccanico non valido.',
      draft: VehicleDraft(
        codiceMeccanico: 'MECH-ERR',
        meccanicoId: 'mechanic-1',
        meccanicoNome: 'Officina',
      ),
    ),
    act: (bloc) => bloc.add(RegistrationWithoutMechanicPressed()),
    expect: () => [
      isA<VehicleRegistrationState>()
          .having((s) => s.currentStep, 'step', 4)
          .having(
            (s) => s.mechanicStatus,
            'stato meccanico',
            MechanicLookupStatus.idle,
          )
          .having((s) => s.message, 'messaggio', isNull)
          .having((s) => s.draft.codiceMeccanico, 'codice', isNull)
          .having((s) => s.draft.meccanicoId, 'id', isNull),
    ],
    verify: (_) => verify(() => saveDraft(any())).called(1),
  );

  blocTest<VehicleRegistrationBloc, VehicleRegistrationState>(
    'salvataggio finale completa anche se la copia foto fallisce',
    setUp: () => when(() => saveVehicle(any())).thenAnswer(
      (_) async => const Right(
        VehicleSaveOutcome(vehicleId: 'vehicle-1', photoSaved: false),
      ),
    ),
    build: buildBloc,
    seed: () => const VehicleRegistrationState(
      currentStep: 4,
      draft: VehicleDraft(targa: 'AB123CD'),
    ),
    act: (bloc) => bloc.add(WorkLogStepSubmitted()),
    expect: () => [
      isA<VehicleRegistrationState>().having(
        (s) => s.status,
        'status',
        RegistrationStatus.loading,
      ),
      isA<VehicleRegistrationState>()
          .having((s) => s.status, 'status', RegistrationStatus.completed)
          .having((s) => s.photoWarning, 'warning foto', true),
    ],
    verify: (_) => verify(() => clearDraft()).called(1),
  );
}
