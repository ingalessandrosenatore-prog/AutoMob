import '../../features/vehicle/domain/entities/vehicle.dart';
import '../../features/vehicle/presentation/bloc/vehicle_removal_cubit.dart';
import '../../features/vehicle/domain/entities/vehicle_edit_result.dart';
import '../../features/vehicle/presentation/pages/vehicle_removal_page.dart';
import '../../features/vehicle/presentation/bloc/vehicle_registration_bloc.dart';
import '../../features/vehicle/presentation/bloc/vehicle_registration_event.dart';
import '../../features/auth/presentation/pages/google_registration_page.dart';
import 'package:auto_mob_v1/features/dashboard/presentation/pages/home_view.dart';
import 'package:auto_mob_v1/core/router/am_animated_branch_container.dart';
import 'package:auto_mob_v1/features/servizi/presentation/pages/servizi_page.dart';
import 'package:auto_mob_v1/features/work_log/presentation/pages/midify_item.dart';
import 'package:auto_mob_v1/features/work_log/presentation/pages/owner_work_log_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:automob_work_log/automob_work_log.dart' as shared_work_log;
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/auth/presentation/pages/splash_screen.dart';
import '../../features/auth/presentation/pages/login_view.dart';
import '../../features/auth/presentation/pages/registration_view.dart';
import '../../features/auth/presentation/pages/email_verification_page.dart';
import '../../features/dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../features/dashboard/presentation/bloc/dashboard_event.dart';
import '../../features/dashboard/presentation/bloc/connect_mechanic_cubit.dart';
import '../../features/dashboard/presentation/bloc/disconnect_mechanic_cubit.dart';
import '../../features/dashboard/presentation/bloc/notification_prompt_bloc.dart';
import '../../features/dashboard/presentation/widgets/mechanic_details_sheet.dart';
import '../../features/future_work/presentation/bloc/future_work_report_cubit.dart';
import '../../features/future_work/presentation/pages/future_work_report_page.dart';
import '../../features/settings/presentation/pages/settings_view.dart';
import '../../features/vehicle/domain/entities/mechanic_summary.dart';
import '../../features/vehicle/presentation/pages/vehicle_registration_page.dart';
import '../../features/vehicle/presentation/widgets/km_update_pop_up.dart';
import '../../features/vehicle/presentation/widgets/revision_update_pop_up.dart';
import '../../features/work_log/presentation/pages/owner_work_log_wizard_page.dart';
import '../../features/work_log/domain/entities/work_log_row.dart';
import '../types/enum_pop_up.dart';
import '../di/injection_container.dart' as di;
import 'am_transition_page.dart';
import 'go_router_refresh_stream.dart';
import 'dashboard_startup.dart';
import '../../features/dashboard/presentation/bloc/dashboard_state.dart';
import 'shell_scaffold.dart';

class AppRouter {
  static final rootNavigatorKey = GlobalKey<NavigatorState>();

  // Istanza unica dell'AuthBloc (registrato come lazy singleton nel DI):
  // e' la sorgente di verita' per capire dove mandare l'utente.
  static final AuthBloc _auth = di.sl<AuthBloc>();
  static final dashboardStartup = DashboardStartup(
    () => di.sl<DashboardBloc>(),
    reset: () => di.sl.resetLazySingleton<DashboardBloc>(),
  );
  static final _startupAnimationFinished = ValueNotifier(false);

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    // Ogni cambio di stato dell'auth fa rivalutare la `redirect`.
    refreshListenable: Listenable.merge([
      GoRouterRefreshStream(_auth.stream),
      _startupAnimationFinished,
      dashboardStartup,
    ]),
    redirect: _guard,
    routes: [
      GoRoute(
        path: '/google-registration',
        builder: (_, state) => const GoogleRegistrationPage(),
      ),
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => ListenableBuilder(
          listenable: Listenable.merge([
            dashboardStartup,
            _startupAnimationFinished,
          ]),
          builder: (context, _) {
            final dashboard = dashboardStartup.state;
            final feedback =
                _startupAnimationFinished.value &&
                _auth.state is AuthAuthenticated;
            return SplashScreen(
              onAnimationFinished: () => _startupAnimationFinished.value = true,
              checkSession: _auth.state is AuthInitial,
              playIntro: !_startupAnimationFinished.value,
              waiting: feedback && dashboard is! DashboardError,
              error: feedback && dashboard is DashboardError
                  ? dashboard.message
                  : null,
              onRetry: dashboardStartup.retry,
            );
          },
        ),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: '/registration',
        name: 'registration',
        builder: (context, state) => const RegistrationView(),
      ),
      GoRoute(
        path: '/verify-email',
        name: 'verify-email',
        builder: (context, state) {
          final authState = _auth.state;
          final email = authState is AuthEmailVerificationPending
              ? authState.email
              : '';
          final countdownSeconds = authState is AuthEmailVerificationPending
              ? authState.countdownSeconds
              : 120;
          return EmailVerificationPage(
            email: email,
            initialCountdownSeconds: countdownSeconds,
          );
        },
      ),

      // indexedStack: tiene VIVE tutte e 3 le tab contemporaneamente (solo la
      // corrente e' visibile, le altre restano montate). Cambiare tab non
      // ricostruisce piu' la pagina da zero -> niente scatto entrando su
      // "Lavori" (prima ogni tab veniva smontata e il suo header liquid-glass
      // ricompilato), e lo scroll di ogni tab e' preservato.
      StatefulShellRoute(
        navigatorContainerBuilder: (context, navigationShell, children) =>
            AmAnimatedBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        builder: (context, state, navigationShell) =>
            ShellScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) {
                  final authState = _auth.state;
                  if (authState is! AuthAuthenticated) {
                    return const SplashScreen();
                  }

                  return MultiBlocProvider(
                    providers: [
                      BlocProvider<DashboardBloc>.value(
                        value: di.sl<DashboardBloc>(),
                      ),
                      BlocProvider<NotificationPromptBloc>(
                        create: (_) => di.sl<NotificationPromptBloc>(),
                      ),
                    ],
                    child: HomeView(
                      authenticatedUser: authState.user,
                      initialVehicleId: state.uri.queryParameters['vehicleId'],
                      routeAnimation: AmShellBranchRepaintScope.maybeOf(
                        context,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/lavori',
                name: 'lavori',
                builder: (context, state) => shared_work_log.WorkLogFeature(
                  launch: const shared_work_log.OwnerWorkLogLaunch(),
                  dependencies: shared_work_log.WorkLogDependencies(
                    repository: di.sl<shared_work_log.WorkLogRepository>(),
                  ),
                  routeAnimation: AmShellBranchRepaintScope.maybeOf(context),
                  onWorkSaved: (result) => di.sl<DashboardBloc>().add(
                    FutureWorkResolvedWithWork(result.resolvedReportIds),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/servizi',
                name: 'servizi',
                builder: (context, state) => const ServiziPage(),
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/settings',
        name: 'settings',
        pageBuilder: (context, state) =>
            AmFadeThroughPage(key: state.pageKey, child: const SettingsView()),
      ),

      GoRoute(
        path: '/addVeichle',
        name: 'aggiungi_veicolo',
        pageBuilder: (context, state) => AmFadeThroughPage(
          key: state.pageKey,
          child: BlocProvider(
            create: (_) =>
                di.sl<VehicleRegistrationBloc>()..add(RegistrationStarted()),
            child: const VehicleRegistrationPage(),
          ),
        ),
      ),

      GoRoute(
        path: '/modifica-veicolo',
        name: 'modifica_veicolo',
        redirect: (context, state) => state.extra is Vehicle ? null : '/home',
        pageBuilder: (context, state) => AmFadeThroughPage<VehicleEditResult>(
          key: state.pageKey,
          child: BlocProvider(
            create: (_) =>
                di.createVehicleRegistrationBloc(state.extra! as Vehicle),
            child: const VehicleRegistrationPage(),
          ),
        ),
      ),
      GoRoute(
        path: '/rimuovi-veicolo',
        name: 'rimuovi_veicolo',
        redirect: (context, state) => state.extra is Vehicle ? null : '/home',
        pageBuilder: (context, state) => CustomTransitionPage<bool>(
          key: state.pageKey,
          opaque: false,
          barrierColor: Colors.black54,
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
          child: BlocProvider(
            create: (_) =>
                di.sl<VehicleRemovalCubit>(param1: state.extra! as Vehicle),
            child: const VehicleRemovalPage(),
          ),
        ),
      ),

      GoRoute(
        path: '/work-log-wizard',
        name: 'aggiungi_lavoro',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return AmFadeThroughPage(
            key: state.pageKey,
            direction: extra['slideFromLeft'] == true
                ? AmPageSlideDirection.fromLeft
                : AmPageSlideDirection.fromRight,
            child: OwnerWorkLogWizardPage(
              workLogContext: shared_work_log.WorkLogLaunchContext(
                vehicleId: extra['vehicleId'] as String,
                vehicleName: (extra['vehicleName'] as String?) ?? 'Veicolo',
                currentKm: extra['currentKm'] as int,
                initialCustomName: extra['initialCustomName'] as String? ?? '',
                initialNotes: extra['initialNotes'] as String? ?? '',
                sourceReportId: extra['sourceReportId'] as String?,
                initialWorkType: switch (extra['initialWorkType']) {
                  final EnumPopUp value => value.dbValue,
                  final String value => value,
                  _ => shared_work_log.WorkLogType.other.wireValue,
                },
              ),
              cubit: di.sl<shared_work_log.WorkLogEditorCubit>(),
            ),
          );
        },
      ),

      GoRoute(
        path: '/future-work/report',
        name: 'segnala_problema',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return AmFadeThroughPage(
            key: state.pageKey,
            child: FutureWorkReportPage(
              vehicleId: (extra?['vehicleId'] as String?) ?? '',
              vehicleName: (extra?['vehicleName'] as String?) ?? 'Veicolo',
              cubit: di.sl<FutureWorkReportCubit>(),
            ),
          );
        },
      ),

      GoRoute(
        path: '/work-log-detail',
        name: 'dettaglio_lavoro',
        pageBuilder: (context, state) {
          final work = state.extra;
          final detailLaunch =
              shared_work_log.WorkLogDetailLaunch.tryFromRouteExtra(work);
          if (detailLaunch != null) {
            return AmFadeThroughPage(
              key: state.pageKey,
              child: OwnerWorkLogDetailPage.shared(
                entry: detailLaunch.entry,
                currentKm: detailLaunch.currentKm,
                onAddPressed: (type) async {
                  final saved = await context
                      .pushNamed<shared_work_log.WorkLogSaveResult>(
                        'aggiungi_lavoro',
                        extra: {
                          'vehicleId': detailLaunch.entry.vehicleId,
                          'vehicleName': detailLaunch.vehicleName,
                          'currentKm': detailLaunch.currentKm,
                          'initialWorkType': type.wireValue,
                          'slideFromLeft': true,
                        },
                      );
                  if (saved != null && context.mounted) {
                    di.sl<DashboardBloc>().add(
                      FutureWorkResolvedWithWork(saved.resolvedReportIds),
                    );
                    context.pop(true);
                  }
                },
              ),
            );
          }
          if (work is shared_work_log.WorkLogEntry) {
            return AmFadeThroughPage(
              key: state.pageKey,
              child: OwnerWorkLogDetailPage.shared(entry: work),
            );
          }
          if (work is! WorkLogRow) {
            return AmFadeThroughPage(
              key: state.pageKey,
              child: const _WorkLogDetailUnavailablePage(),
            );
          }
          return AmFadeThroughPage(
            key: state.pageKey,
            child: OwnerWorkLogDetailPage(work: work),
          );
        },
      ),

      GoRoute(
        path: '/parts',
        name: 'parts',
        pageBuilder: (context, state) =>
            AmFadeThroughPage(key: state.pageKey, child: const Midifyitem()),
      ),

      GoRoute(
        path: '/updatePopUp',
        name: 'updateKm',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final currentKm = (extra?['currentKm'] as String?) ?? '0';
          final estimatedKm =
              (extra?['estimatedKm'] as int?) ?? int.tryParse(currentKm) ?? 0;
          final id = (extra?['id'] as String?) ?? '';
          return KmUpdatePopUp(
            vehicleId: id,
            currentKm: currentKm,
            estimatedKm: estimatedKm,
          );
        },
      ),
      GoRoute(
        path: '/updateRevision',
        name: 'updateRevision',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return RevisionUpdatePopUp(
            vehicleId: (extra?['id'] as String?) ?? '',
            currentRevisionDate: extra?['currentRevisionDate'] as DateTime?,
            createCubit: () => di.sl(),
          );
        },
      ),
      GoRoute(
        path: '/mechanicDetails',
        name: 'mechanicDetails',
        pageBuilder: (context, state) {
          final extra = state.extra! as Map<String, dynamic>;
          return MechanicDetailsPopUp(
            vehicleId: extra['vehicleId'] as String,
            mechanic: extra['mechanic'] as MechanicSummary?,
            createCubit: () => di.sl<ConnectMechanicCubit>(),
            createDisconnectCubit: () => di.sl<DisconnectMechanicCubit>(),
          );
        },
      ),
    ],
  );

  /// Apre la dashboard dal tap su una notifica ricevuta.
  static Future<void> openNotification(Map<String, dynamic> data) async {
    // A cold start il messaggio FCM puo' arrivare mentre AuthBloc e GoRouter
    // stanno ancora mostrando lo splash. Aspettiamo la sessione e il primo
    // frame stabile: cosi' non proviamo ad aprire una route troppo presto.
    if (_auth.state is! AuthAuthenticated) {
      await _auth.stream.firstWhere((state) => state is AuthAuthenticated);
    }
    await WidgetsBinding.instance.endOfFrame;

    final works = data['type'] == 'maintenance_kpi';
    final vehicleId = data['vehicle_id']?.toString();
    final selectedVehicle = vehicleId == null || vehicleId.isEmpty
        ? null
        : vehicleId;
    final destination = works
        ? '/lavori'
        : Uri(
            path: '/home',
            queryParameters: {'vehicleId': ?selectedVehicle},
          ).toString();

    if (router.routeInformationProvider.value.uri.path == '/splash' &&
        (!_startupAnimationFinished.value ||
            dashboardStartup.state is! DashboardLoaded)) {
      router.go(
        Uri(
          path: '/splash',
          queryParameters: {
            if (works) 'works': '1',
            'vehicleId': ?selectedVehicle,
          },
        ).toString(),
      );
      return;
    }
    router.go(destination);
  }

  /// In foreground FCM non mostra automaticamente il banner su Android.
  /// Mostriamo quindi uno SnackBar usando il navigator principale.
  static void showForegroundNotification({
    required String title,
    required String body,
  }) {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text('$title\n$body')));
  }

  /// Unico punto che decide la navigazione legata all'auth.
  /// Ritorna la rotta verso cui reindirizzare, oppure `null` per restare
  /// dove si e'.
  static String? _guard(BuildContext context, GoRouterState state) {
    final s = _auth.state;
    final loc = state.uri.path;

    final atGoogle = loc == '/google-registration';
    final atAuth = loc == '/login' || loc == '/registration' || atGoogle;
    final atVerification = loc == '/verify-email';
    final atSplash = loc == '/splash';

    // Auth starts on the first frame; both auth and the intro must be ready.
    if (atSplash && !_startupAnimationFinished.value) return null;

    // Stati transitori: non forzo nulla. All'avvio resto sullo splash
    // (initialLocation), durante un login/logout resto sulla pagina
    // corrente che mostra spinner/errore via BlocBuilder.
    if (s is AuthOwnerProfilePending) {
      return atGoogle ? null : '/google-registration';
    }
    if (s is AuthError || s is AuthOAuthWaiting) {
      return atAuth ? null : '/login';
    }
    if (s is AuthInitial || s is AuthLoading) {
      return (atAuth || atSplash || atVerification) ? null : '/login';
    }

    if (s is AuthEmailVerificationPending) {
      return atVerification ? null : '/verify-email';
    }

    // Autenticato: se sono ancora su splash/login/registration vado a home.
    if (s is AuthAuthenticated) {
      final loaded = dashboardStartup.state is DashboardLoaded;
      if (atSplash) {
        if (!loaded) return null;
        final params = state.uri.queryParameters;
        if (params['works'] == '1') return '/lavori';
        return Uri(
          path: '/home',
          queryParameters: {'vehicleId': ?params['vehicleId']},
        ).toString();
      }
      return (atAuth || atVerification) ? (loaded ? '/home' : '/splash') : null;
    }

    // Non autenticato (AuthUnauthenticated / AuthLoggedOut):
    // se sono su login o registration resto, altrimenti torno al login.
    return atAuth ? null : '/login';
  }
}

class _WorkLogDetailUnavailablePage extends StatelessWidget {
  const _WorkLogDetailUnavailablePage();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: FilledButton(
        onPressed: () => context.go('/lavori'),
        child: const Text('Torna ai lavori'),
      ),
    ),
  );
}
