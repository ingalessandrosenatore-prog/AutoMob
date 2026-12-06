import '../../features/vehicle/domain/entities/vehicle.dart';
import '../../features/vehicle/domain/usecases/update_vehicle_details.dart';
import '../../features/vehicle/domain/usecases/save_cropped_vehicle_photo.dart';
import '../../features/vehicle/domain/usecases/remove_vehicle.dart';
import '../../features/vehicle/presentation/bloc/vehicle_edit_session.dart';
import '../../features/vehicle/presentation/bloc/vehicle_removal_cubit.dart';
import 'package:image_picker/image_picker.dart';

import '../../features/vehicle/data/datasources/registration_photo_data_source.dart';
import '../../features/vehicle/data/datasources/registration_plate_ocr_data_source.dart';
import '../../features/vehicle/data/repositories/registration_photo_repository_impl.dart';
import '../../features/vehicle/domain/repositories/registration_photo_repository.dart';
import '../../features/vehicle/domain/usecases/pick_registration_photo.dart';
import '../../features/vehicle/domain/usecases/prepare_registration_photo.dart';
import '../../features/future_work/domain/usecases/mark_future_work_done.dart';
import '../../features/auth/domain/usecases/resolve_owner_access.dart';
import '../../features/auth/domain/repositories/owner_access_repository.dart';
import '../../features/auth/data/repositories/owner_access_repository_impl.dart';
import '../../features/auth/data/datasources/owner_access_remote_data_source.dart';
import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:automob_work_log/automob_work_log.dart' as shared_work_log;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/theme_cubit.dart';
import '../theme/theme_preferences.dart';

// Auth
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/check_session.dart';
import '../../features/auth/domain/usecases/get_pending_verification_email.dart';
import '../../features/auth/domain/usecases/login_with_email.dart';
import '../../features/auth/domain/usecases/login_with_google.dart';
import '../../features/auth/domain/usecases/login_with_apple.dart';
import '../../features/auth/domain/usecases/signup_with_email.dart';
import '../../features/auth/domain/usecases/logout.dart';
import '../../features/auth/domain/usecases/leave_email_verification.dart';
import '../../features/auth/domain/usecases/observe_authenticated_users.dart';
import '../../features/auth/domain/usecases/resend_confirmation_email.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';

// Notifications
import '../../features/notifications/data/datasources/firebase_messaging_data_source.dart';
import '../../features/notifications/data/datasources/notification_local_data_source.dart';
import '../../features/notifications/data/datasources/notification_remote_data_source.dart';
import '../../features/notifications/data/repositories/notification_repository_impl.dart';
import '../../features/notifications/domain/repositories/notification_repository.dart';
import '../../features/notifications/domain/usecases/observe_notification_messages.dart';
import '../../features/notifications/domain/usecases/postpone_notification_permission.dart';
import '../../features/notifications/domain/usecases/register_device_token.dart';
import '../../features/notifications/domain/usecases/request_notification_permission.dart';
import '../../features/notifications/domain/usecases/should_offer_notification_permission.dart';
import '../../features/notifications/domain/usecases/unregister_device_token.dart';
import '../../features/notifications/presentation/services/notification_message_coordinator.dart';

// Vehicle
import '../../features/vehicle/data/datasources/vehicle_draft_local_data_source.dart';
import '../../features/vehicle/data/datasources/vehicle_remote_data_source.dart';
import '../../features/vehicle/data/datasources/vehicle_lookup_remote_data_source.dart';
import '../../features/vehicle/data/repositories/vehicle_repository_impl.dart';
import '../../features/vehicle/data/repositories/vehicle_lookup_repository_impl.dart';
import '../../features/vehicle/domain/repositories/vehicle_repository.dart';
import '../../features/vehicle/domain/repositories/vehicle_lookup_repository.dart';
import '../../features/vehicle/domain/usecases/save_draft_step.dart';
import '../../features/vehicle/domain/usecases/save_vehicle.dart';
import '../../features/vehicle/domain/usecases/get_vehicles.dart';
import '../../features/vehicle/domain/usecases/update_vehicle_km.dart';
import '../../features/vehicle/domain/usecases/add_fuel_expense.dart';
import '../../features/vehicle/domain/usecases/update_vehicle_revision.dart';
import '../../features/vehicle/domain/usecases/update_vehicle_photo.dart';
import '../../features/vehicle/domain/usecases/compute_maintenance_kpis.dart';
import '../../features/vehicle/domain/usecases/lookup_vehicle_by_plate.dart';
import '../../features/vehicle/domain/usecases/lookup_mechanic_by_code.dart';
import '../../features/vehicle/domain/usecases/load_vehicle_draft.dart';
import '../../features/vehicle/domain/usecases/clear_vehicle_draft.dart';
import '../../features/vehicle/domain/usecases/connect_mechanic.dart';
import '../../features/vehicle/domain/usecases/disconnect_mechanic.dart';
import '../../features/vehicle/presentation/bloc/add_vehicle_bloc.dart';
import '../../features/vehicle/presentation/bloc/km_update_cubit.dart';
import '../../features/vehicle/presentation/bloc/revision_update_cubit.dart';
import '../../features/vehicle/presentation/bloc/vehicle_registration_bloc.dart';

// Dashboard
import '../../features/dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../features/dashboard/presentation/bloc/connect_mechanic_cubit.dart';
import '../../features/dashboard/presentation/bloc/disconnect_mechanic_cubit.dart';
import '../../features/dashboard/presentation/bloc/notification_prompt_bloc.dart';
import '../../features/dashboard/domain/usecases/calculate_maintenance_cost.dart';
import '../../features/dashboard/domain/usecases/get_fuel_cost_for_period.dart';

// Future work
import '../../features/future_work/data/datasources/future_work_remote_data_source.dart';
import '../../features/future_work/data/repositories/future_work_repository_impl.dart';
import '../../features/future_work/domain/repositories/future_work_repository.dart';
import '../../features/future_work/domain/usecases/create_future_work_report.dart';
import '../../features/future_work/domain/usecases/get_latest_open_future_works.dart';
import '../../features/future_work/presentation/bloc/future_work_report_cubit.dart';

// WorkLog

final sl = GetIt.instance;

VehicleRegistrationBloc createVehicleRegistrationBloc([Vehicle? vehicle]) =>
    VehicleRegistrationBloc(
      lookupVehicleByPlate: sl(),
      lookupMechanicByCode: sl(),
      saveDraftStep: sl(),
      loadVehicleDraft: sl(),
      clearVehicleDraft: sl(),
      saveVehicle: sl(),
      pickRegistrationPhoto: sl(),
      prepareRegistrationPhoto: sl(),
      editSession: vehicle == null
          ? null
          : VehicleEditSession(
              vehicle: vehicle,
              updateDetails: sl(),
              savePhoto: sl(),
            ),
    );

Future<void> init({bool firebaseAvailable = false}) async {
  await _initSupabase();
  await _initSharedPreferences();
  _initTheme();
  _initNotifications(firebaseAvailable: firebaseAvailable);
  await _initAuth();
  await _initVehicle();
  _initFutureWork();
  await _initDashboard();
  _initWorkLog();
}

void _initFutureWork() {
  sl.registerLazySingleton<MarkFutureWorkDone>(() => MarkFutureWorkDone(sl()));
  sl.registerLazySingleton<FutureWorkRemoteDataSource>(
    () => SupabaseFutureWorkRemoteDataSource(sl()),
  );
  sl.registerLazySingleton<FutureWorkRepository>(
    () => FutureWorkRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<CreateFutureWorkReport>(
    () => CreateFutureWorkReport(sl()),
  );
  sl.registerLazySingleton<GetLatestOpenFutureWorks>(
    () => GetLatestOpenFutureWorks(sl()),
  );
  sl.registerFactory<FutureWorkReportCubit>(() => FutureWorkReportCubit(sl()));
}

void _initNotifications({required bool firebaseAvailable}) {
  sl.registerLazySingleton<FirebaseMessagingDataSource>(
    () => FirebaseMessagingDataSourceImpl(firebaseAvailable: firebaseAvailable),
  );
  sl.registerLazySingleton<NotificationLocalDataSource>(
    () => NotificationLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<NotificationRemoteDataSource>(
    () => NotificationRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<NotificationRepository>(
    () =>
        NotificationRepositoryImpl(messaging: sl(), local: sl(), remote: sl()),
  );

  sl.registerLazySingleton<ShouldOfferNotificationPermission>(
    () => ShouldOfferNotificationPermission(sl()),
  );
  sl.registerLazySingleton<RequestNotificationPermission>(
    () => RequestNotificationPermission(sl()),
  );
  sl.registerLazySingleton<PostponeNotificationPermission>(
    () => PostponeNotificationPermission(sl()),
  );
  sl.registerLazySingleton<RegisterDeviceToken>(
    () => RegisterDeviceToken(sl()),
  );
  sl.registerLazySingleton<UnregisterDeviceToken>(
    () => UnregisterDeviceToken(sl()),
  );
  sl.registerLazySingleton<ObserveNotificationMessages>(
    () => ObserveNotificationMessages(sl()),
  );
  sl.registerLazySingleton<NotificationMessageCoordinator>(
    () => NotificationMessageCoordinator(
      messages: sl(),
      registerDeviceToken: sl(),
    ),
    dispose: (coordinator) => coordinator.dispose(),
  );
}

Future<void> _initSupabase() async {
  const url = String.fromEnvironment('SUPABASE_URL');
  const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (url.isEmpty || publishableKey.isEmpty) {
    throw StateError(
      'Configurazione Supabase assente. Avvia con '
      '--dart-define-from-file=.env (vedi .env.example).',
    );
  }
  await Supabase.initialize(url: url, publishableKey: publishableKey);
  sl.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);
}

Future<void> _initSharedPreferences() async {
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);
}

void _initTheme() {
  sl.registerLazySingleton<ThemePreferences>(() => ThemePreferences(sl()));
  sl.registerLazySingleton<ThemeCubit>(
    () => ThemeCubit(sl()),
    dispose: (cubit) => cubit.close(),
  );
}

Future<void> _initAuth() async {
  sl.registerLazySingleton<OwnerAccessRemoteDataSource>(
    () => OwnerAccessRemoteDataSource(sl()),
  );
  sl.registerLazySingleton<OwnerAccessRepository>(
    () => OwnerAccessRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<ResolveOwnerAccess>(() => ResolveOwnerAccess(sl()));
  sl.registerLazySingleton<AuthBloc>(
    () => AuthBloc(
      checkSession: sl(),
      resolveOwnerAccess: sl(),
      getPendingVerificationEmail: sl(),
      loginWithEmail: sl(),
      loginWithGoogle: sl(),
      loginWithApple: sl(),
      signupWithEmail: sl(),
      logout: sl(),
      resendConfirmationEmail: sl(),
      leaveEmailVerification: sl(),
      observeAuthenticatedUsers: sl(),
    ),
  );

  sl.registerLazySingleton<CheckSession>(() => CheckSession(sl()));
  sl.registerLazySingleton<GetPendingVerificationEmail>(
    () => GetPendingVerificationEmail(sl()),
  );
  sl.registerLazySingleton<LoginWithEmail>(() => LoginWithEmail(sl()));
  sl.registerLazySingleton<LoginWithGoogle>(() => LoginWithGoogle(sl()));
  sl.registerLazySingleton<LoginWithApple>(() => LoginWithApple(sl()));
  sl.registerLazySingleton<SignupWithEmail>(() => SignupWithEmail(sl()));
  sl.registerLazySingleton<Logout>(() => Logout(sl()));
  sl.registerLazySingleton<ResendConfirmationEmail>(
    () => ResendConfirmationEmail(sl()),
  );
  sl.registerLazySingleton<LeaveEmailVerification>(
    () => LeaveEmailVerification(sl()),
  );
  sl.registerLazySingleton<ObserveAuthenticatedUsers>(
    () => ObserveAuthenticatedUsers(sl()),
  );

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      beforeLogout: () async {
        // Il token va disattivato mentre il JWT dell'utente e' ancora valido.
        await sl<UnregisterDeviceToken>()();
      },
    ),
  );
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(supabaseClient: sl()),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(sl()),
  );
}

Future<void> _initVehicle() async {
  final appDir = await getApplicationDocumentsDirectory();
  final cartellaFoto = Directory('${appDir.path}/foto_veicoli');
  if (!await cartellaFoto.exists()) {
    await cartellaFoto.create(recursive: true);
  }

  // BLoC — factory: nuova istanza ad ogni apertura del wizard
  sl.registerFactory<AddVehicleBloc>(
    () => AddVehicleBloc(saveDraftStep: sl(), saveVehicle: sl()),
  );

  // Use Cases
  sl.registerLazySingleton<SaveDraftStep>(() => SaveDraftStep(sl()));
  sl.registerLazySingleton<SaveVehicle>(() => SaveVehicle(sl()));
  sl.registerLazySingleton<LoadVehicleDraft>(() => LoadVehicleDraft(sl()));
  sl.registerLazySingleton<ClearVehicleDraft>(() => ClearVehicleDraft(sl()));
  sl.registerLazySingleton<GetVehicles>(() => GetVehicles(sl()));
  sl.registerLazySingleton<UpdateVehicleKm>(() => UpdateVehicleKm(sl()));
  sl.registerLazySingleton<AddFuelExpense>(() => AddFuelExpense(sl()));
  sl.registerLazySingleton<UpdateVehicleRevision>(
    () => UpdateVehicleRevision(sl()),
  );
  sl.registerLazySingleton<UpdateVehiclePhoto>(() => UpdateVehiclePhoto(sl()));
  sl.registerLazySingleton<ConnectMechanic>(() => ConnectMechanic(sl()));
  sl.registerLazySingleton<DisconnectMechanic>(() => DisconnectMechanic(sl()));

  // Cubit modale "Aggiorna KM" — factory: nuova istanza ad ogni apertura.
  sl.registerFactory<KmUpdateCubit>(() => KmUpdateCubit(sl(), sl()));
  sl.registerFactory<RevisionUpdateCubit>(() => RevisionUpdateCubit(sl()));
  sl.registerFactory<ConnectMechanicCubit>(() => ConnectMechanicCubit(sl()));
  sl.registerFactory<DisconnectMechanicCubit>(
    () => DisconnectMechanicCubit(sl()),
  );

  // Repository
  sl.registerLazySingleton<VehicleRepository>(
    () => VehicleRepositoryImpl(localDataSource: sl(), remoteDataSource: sl()),
  );

  // Data Sources
  sl.registerLazySingleton<VehicleDraftLocalDataSource>(
    () => VehicleDraftLocalDataSourceImpl(sl(), dirPAth: cartellaFoto.path),
  );
  sl.registerLazySingleton<VehicleRemoteDataSource>(
    () => VehicleRemoteDataSourceImpl(supabaseClient: sl()),
  );

  sl.registerLazySingleton<RegistrationPhotoRepository>(
    () => RegistrationPhotoRepositoryImpl(
      RegistrationPhotoDataSource(
        ImagePicker(),
        const RegistrationPlateOcrDataSource(),
        cartellaFoto,
      ),
      sl(),
    ),
  );
  sl.registerLazySingleton(() => PickRegistrationPhoto(sl()));
  sl.registerLazySingleton(() => PrepareRegistrationPhoto(sl()));

  // Registrazione veicolo.
  sl.registerFactory<VehicleRegistrationBloc>(
    () => createVehicleRegistrationBloc(),
  );
  sl.registerLazySingleton(() => UpdateVehicleDetails(sl()));
  sl.registerLazySingleton(() => SaveCroppedVehiclePhoto(sl()));
  sl.registerLazySingleton(() => RemoveVehicle(sl()));
  sl.registerFactoryParam<VehicleRemovalCubit, Vehicle, void>(
    (vehicle, _) => VehicleRemovalCubit(sl(), vehicle),
  );
  sl.registerLazySingleton<LookupVehicleByPlate>(
    () => LookupVehicleByPlate(sl()),
  );
  sl.registerLazySingleton<LookupMechanicByCode>(
    () => LookupMechanicByCode(sl()),
  );
  sl.registerLazySingleton<VehicleLookupRepository>(
    () => VehicleLookupRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<VehicleLookupRemoteDataSource>(
    () => VehicleLookupRemoteDataSourceImpl(sl()),
  );
}

Future<void> _initDashboard() async {
  // Use case di calcolo KPI: logica pura, nessuna dipendenza -> singleton.
  sl.registerLazySingleton<ComputeMaintenanceKpis>(
    () => ComputeMaintenanceKpis(),
  );
  sl.registerLazySingleton<CalculateMaintenanceCost>(
    () => const CalculateMaintenanceCost(),
  );
  sl.registerLazySingleton<GetFuelCostForPeriod>(
    () => const GetFuelCostForPeriod(),
  );

  // BLoC — lazySingleton: la stessa istanza sopravvive ai cambi di tab, cosi'
  // i dati restano in cache e non si ricaricano ad ogni apertura della home
  // (il caricamento vero riparte solo se lo stato e' ancora Initial/Error —
  // vedi guard in home_view.dart). Resettato al logout in main.dart.
  // Riusa GetVehicles della feature vehicle (domain shared via use case).
  sl.registerLazySingleton<DashboardBloc>(
    () => DashboardBloc(
      getVehicles: sl(),
      computeKpis: sl(),
      updateVehiclePhoto: sl(),
      calculateMaintenanceCost: sl(),
      getFuelCostForPeriod: sl(),
      getLatestOpenFutureWorks: sl(),
      markFutureWorkDone: sl(),
    ),
    dispose: (b) => b.close(),
  );

  // Coordinatore presentation locale alla Home: nuova istanza ad ogni mount.
  // Usa soltanto i use case pubblici della feature notifications.
  sl.registerFactory<NotificationPromptBloc>(
    () => NotificationPromptBloc(
      shouldOfferPermission: sl(),
      requestPermission: sl(),
      postponePermission: sl(),
      registerDeviceToken: sl(),
    ),
  );
}

void _initWorkLog() {
  // Data Source
  // Il vecchio WorkLog resta nel sorgente per compatibilita, ma non viene piu
  // registrato: l'unica implementazione attiva e quella del package condiviso.

  // BLoC — factory con param (vehicleId passato dal popup all'apertura)
  // BLoC storico — lazySingleton: stessa logica di DashboardBloc sopra,
  // cache tra le visite della pagina, guard su Initial/Error, reset al logout.
  sl.registerLazySingleton<shared_work_log.WorkLogRemoteDataSource>(
    () => shared_work_log.SupabaseWorkLogRemoteDataSource(sl()),
  );
  sl.registerLazySingleton<shared_work_log.WorkLogRepository>(
    () => shared_work_log.WorkLogRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<shared_work_log.GetVehicleWorkHistory>(
    () => shared_work_log.GetVehicleWorkHistory(sl()),
  );
  sl.registerLazySingleton<shared_work_log.GetWorkLogVehicles>(
    () => shared_work_log.GetWorkLogVehicles(sl()),
  );
  sl.registerFactory<shared_work_log.WorkLogVehiclesCubit>(
    () => shared_work_log.WorkLogVehiclesCubit(getWorkLogVehicles: sl()),
  );
  sl.registerFactory<shared_work_log.WorkLogHistoryBloc>(
    () => shared_work_log.WorkLogHistoryBloc(getVehicleWorkHistory: sl()),
  );
  sl.registerLazySingleton<shared_work_log.CreateWorkLog>(
    () => shared_work_log.CreateWorkLog(sl()),
  );
  sl.registerLazySingleton<shared_work_log.GetOpenWorkLogReports>(
    () => shared_work_log.GetOpenWorkLogReports(sl()),
  );
  sl.registerLazySingleton<shared_work_log.GetWorkLogPartsData>(
    () => shared_work_log.GetWorkLogPartsData(sl()),
  );
  sl.registerFactory<shared_work_log.WorkLogEditorCubit>(
    () => shared_work_log.WorkLogEditorCubit(
      createWorkLog: sl(),
      getOpenReports: sl(),
      getPartsData: sl(),
    ),
  );
}
