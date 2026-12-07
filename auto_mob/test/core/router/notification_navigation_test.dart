import 'package:auto_mob_v1/core/di/injection_container.dart' as di;
import 'package:auto_mob_v1/core/router/app_router.dart';
import 'package:auto_mob_v1/features/auth/domain/entities/app_user.dart';
import 'package:auto_mob_v1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:auto_mob_v1/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends Mock implements AuthBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('il tap apre Home e rispetta splash e login in corso', () {
    final auth = _Auth();
    di.sl.registerSingleton<AuthBloc>(auth);
    addTearDown(() => di.sl.unregister<AuthBloc>());
    when(() => auth.stream).thenAnswer((_) => const Stream.empty());
    when(() => auth.state).thenReturn(
      AuthAuthenticated(
        user: const AppAuthUser(id: 'owner', email: 'owner@example.test'),
      ),
    );
    final router = AppRouter.router;
    addTearDown(router.dispose);
    String path() => router.routeInformationProvider.value.uri.path;

    router.go('/splash');
    AppRouter.openNotification();
    expect(path(), '/splash');

    router.go('/lavori');
    AppRouter.openNotification();
    expect(path(), '/home');

    when(() => auth.state).thenReturn(AuthUnauthenticated());
    router.go('/login');
    AppRouter.openNotification();
    expect(path(), '/login');
  });
}
