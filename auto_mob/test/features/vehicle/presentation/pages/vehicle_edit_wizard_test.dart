import 'dart:io';

import 'package:auto_mob_v1/core/widgets/app_bar/am_wizard_app_bar.dart';
import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle.dart';
import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle_draft.dart';
import 'package:auto_mob_v1/features/vehicle/domain/entities/vehicle_edit_result.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/bloc/vehicle_edit_session.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/bloc/vehicle_registration_bloc.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/bloc/vehicle_registration_event.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/bloc/vehicle_registration_state.dart';
import 'package:auto_mob_v1/features/vehicle/presentation/pages/vehicle_registration_page.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class MockVehicleEditSession extends Mock implements VehicleEditSession {}

class MockVehicleRegistrationBloc
    extends MockBloc<VehicleRegistrationEvent, VehicleRegistrationState>
    implements VehicleRegistrationBloc {}

void main() {
  testWidgets(
    'il wizard di modifica restituisce la foto anche chiudendo con X',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final session = MockVehicleEditSession();
      when(() => session.vehicle).thenReturn(Vehicle.placeholder());
      final bloc = MockVehicleRegistrationBloc();
      when(() => bloc.editSession).thenReturn(session);
      when(() => bloc.isEditingVehicle).thenReturn(true);
      whenListen(
        bloc,
        const Stream<VehicleRegistrationState>.empty(),
        initialState: VehicleRegistrationState(
          draft: VehicleDraft(fotoFile: File('/tmp/automob-edited-photo.jpg')),
        ),
      );
      VehicleEditResult? result;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await context.push<VehicleEditResult>('/edit');
                },
                child: const Text('Apri modifica'),
              ),
            ),
          ),
          GoRoute(
            path: '/edit',
            builder: (_, _) => BlocProvider<VehicleRegistrationBloc>.value(
              value: bloc,
              child: const VehicleRegistrationPage(),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(routerConfig: router, theme: AmTheme.dark),
      );
      await tester.tap(find.text('Apri modifica'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final header = find.byType(AmWizardAppBar);
      final progress = find.descendant(
        of: header,
        matching: find.byType(AmWizardProgress),
      );
      final indicator = tester.widget<AmWizardProgress>(progress);
      expect(indicator.steps, ['Foto', 'Dati', 'Lavori']);
      expect(indicator.compact, isTrue);
      expect(
        tester.getTopLeft(progress).dy,
        greaterThan(tester.getBottomLeft(find.text('MODIFICA VEICOLO')).dy),
      );

      final action = find.text('Continua con questa foto');
      final headerPosition = tester.getTopLeft(header);
      final actionPosition = tester.getTopLeft(action);
      final photos = find.byType(ListView);
      await tester.drag(photos, const Offset(0, -180));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        Scrollable.of(
          tester.element(find.text('Foto del veicolo')),
        ).position.pixels,
        greaterThan(0),
      );
      expect(tester.getTopLeft(header), headerPosition);
      expect(tester.getTopLeft(action), actionPosition);

      await tester.tap(
        find.byKey(const Key('vehicle-registration-wizard-back-frame')),
      );
      await tester.pumpAndSettle();
      expect(result, (
        detailsChanged: false,
        photoPath: '/tmp/automob-edited-photo.jpg',
      ));
    },
  );
}
