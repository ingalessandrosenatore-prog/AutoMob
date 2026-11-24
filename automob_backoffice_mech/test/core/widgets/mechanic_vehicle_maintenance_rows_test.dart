import 'package:automob_backoffice_mech/core/widgets/mechanic_vehicle_card_work_models.dart';
import 'package:automob_backoffice_mech/core/widgets/mechanic_vehicle_card_works_drawer.dart';
import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final theme in [AmTheme.light, AmTheme.dark]) {
    testWidgets(
      'componenti prima delle segnalazioni, con percentuali e dati assenti',
      (tester) async {
        tester.view.physicalSize = const Size(320, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: MechanicVehicleCardWorksDrawer(
                  mandatoryWorks: [],
                  maintenanceGroups: [
                    MechanicMaintenanceGroupData(
                      title: 'Freni',
                      components: [
                        MechanicMaintenanceComponentData(
                          name: 'Pastiglie',
                          percentage: 50,
                          alertPercentage: 0,
                        ),
                        MechanicMaintenanceComponentData(
                          name: 'Liquido freni',
                          percentage: null,
                          alertPercentage: null,
                        ),
                      ],
                    ),
                    MechanicMaintenanceGroupData(
                      title: 'Gomme',
                      components: [
                        MechanicMaintenanceComponentData(
                          name: 'Pneumatici',
                          percentage: 80,
                          alertPercentage: 80,
                        ),
                        MechanicMaintenanceComponentData(
                          name: 'Inversione',
                          percentage: 19.8,
                          alertPercentage: 19.8,
                        ),
                      ],
                    ),
                  ],
                  userProblems: [
                    MechanicUserProblemItemData(
                      id: 'report',
                      description: 'Rumore in frenata',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(find.text('Pastiglie'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(find.text('—'), findsOneWidget);
        expect(find.text('19%'), findsOneWidget);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        expect(find.byIcon(Icons.warning_amber_rounded), findsNWidgets(3));
        Icon rowIcon(String name) => tester.widget<Icon>(
          find
              .descendant(
                of: find
                    .ancestor(of: find.text(name), matching: find.byType(Row))
                    .first,
                matching: find.byType(Icon),
              )
              .first,
        );
        final colors = theme.extension<AmThemeColors>()!;
        expect(rowIcon('Pastiglie').color, colors.danger);
        expect(rowIcon('Inversione').color, colors.accent);
        expect(rowIcon('Liquido freni').color, colors.textSecondary);
        expect(rowIcon('Pneumatici').color, colors.textPrimary);
        expect(
          tester.getTopLeft(find.text('MANUTENZIONE')).dy,
          lessThan(tester.getTopLeft(find.text('SEGNALAZIONI UTENTE')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Inversione')).dy,
          lessThan(tester.getTopLeft(find.text('Rumore in frenata')).dy),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
