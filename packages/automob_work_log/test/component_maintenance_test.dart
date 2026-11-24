import 'dart:io';

import 'package:automob_work_log/maintenance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('il modulo condiviso espone solo dominio Dart puro', () {
    final directory = Directory('lib/src/domain/maintenance');
    final directive = RegExp(r"""(?:import|export)\s+['"]([^'"]+)['"]""");
    for (final file in directory.listSync().whereType<File>()) {
      for (final match in directive.allMatches(file.readAsStringSync())) {
        final uri = match.group(1)!;
        expect(
          uri == 'dart:math' ||
              uri == 'package:equatable/equatable.dart' ||
              (!uri.contains(':') &&
                  File('${directory.path}/$uri').existsSync()),
          isTrue,
          reason:
              '${file.path} imports $uri outside the pure maintenance module',
        );
      }
    }
    for (final match in directive.allMatches(
      File('lib/maintenance.dart').readAsStringSync(),
    )) {
      expect(match.group(1), startsWith('src/domain/maintenance/'));
    }
  });

  test(
    'il limite annuale gestisce il 29 febbraio e prevale sui km residui',
    () {
      final row = computePartMaintenance(
        VehicleComponentMaintenance(
          partId: 15,
          intervalKm: 15000,
          intervalYears: 1,
          lastServiceKm: 50000,
          lastServiceDate: DateTime(2024, 2, 29),
        ),
        'Filtro olio',
        51000,
        DateTime(2025, 2, 28),
      );
      expect(row.remainingKm, 14000);
      expect(row.dueDate, DateTime.utc(2025, 2, 28));
      expect(row.percentage, 0);
    },
  );

  test('uno storico sconosciuto conserva percentuale e scadenza assenti', () {
    final row = computePartMaintenance(
      const VehicleComponentMaintenance(
        partId: 15,
        intervalKm: 15000,
        intervalYears: 1,
      ),
      'Filtro olio',
      100000,
      DateTime(2026, 11, 21),
    );
    expect(row.percentage, isNull);
    expect(row.remainingKm, isNull);
    expect(row.dueDate, isNull);
  });
}
