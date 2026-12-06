import 'dart:async';

import 'package:auto_mob_v1/core/router/dashboard_startup.dart';
import 'package:auto_mob_v1/features/auth/domain/entities/app_user.dart';
import 'package:auto_mob_v1/features/auth/presentation/bloc/auth_state.dart';
import 'package:auto_mob_v1/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:auto_mob_v1/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:auto_mob_v1/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDashboardBloc extends Mock implements DashboardBloc {}

void main() {
  setUpAll(() => registerFallbackValue(LoadDashboardData()));

  test(
    'preloads the dashboard once after session resolution and supports retry',
    () async {
      final stream = StreamController<DashboardState>.broadcast();
      final bloc = MockDashboardBloc();
      DashboardState current = DashboardInitial();
      when(() => bloc.state).thenAnswer((_) => current);
      when(() => bloc.stream).thenAnswer((_) => stream.stream);
      when(() => bloc.isClosed).thenReturn(false);
      final startup = DashboardStartup(() => bloc, reset: () {});
      addTearDown(stream.close);
      addTearDown(startup.dispose);

      startup.onAuthState(AuthLoading());
      verifyZeroInteractions(bloc);

      final auth = AuthAuthenticated(
        user: const AppAuthUser(id: 'owner', email: 'owner@example.test'),
      );
      startup.onAuthState(auth);
      startup.onAuthState(auth);
      verify(() => bloc.add(any(that: isA<LoadDashboardData>()))).called(1);

      current = DashboardError(message: 'Offline');
      stream.add(current);
      await Future<void>.delayed(Duration.zero);
      expect(startup.state, same(current));
      startup.retry();
      verify(() => bloc.add(any(that: isA<LoadDashboardData>()))).called(1);

      startup.onAuthState(AuthLoggedOut());
      expect(startup.state, isNull);
    },
  );
}
