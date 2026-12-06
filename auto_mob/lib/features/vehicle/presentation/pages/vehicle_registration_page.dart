import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:common_ui_widget/common_ui_widget.dart';

import '../../../../core/widgets/app_bar/am_wizard_app_bar.dart';
import '../bloc/vehicle_registration_bloc.dart';
import '../bloc/vehicle_registration_event.dart';
import '../bloc/vehicle_registration_state.dart';
import '../widgets/registration/mechanic_step_view.dart';
import '../widgets/registration/photo_step_view.dart';
import '../widgets/registration/plate_step_view.dart';
import '../widgets/registration/verify_step_view.dart';
import '../widgets/registration/vehicle_registration_close_dialog.dart';
import '../widgets/registration/vehicle_registration_footer.dart';
import '../widgets/registration/vehicle_registration_scaffold.dart';
import '../widgets/registration/work_log_step_view.dart';

const _stepLabels = ['Foto', 'Targa', 'Verifica', 'Meccanico', 'Lavori'];

/// Pagina full-screen di registrazione veicolo.
class VehicleRegistrationPage extends StatelessWidget {
  /// Come chiudere la pagina. `null` → `context.pop()` (apertura via route
  /// classica). Quando la pagina vive dentro una transizione custom (es.
  /// LiquidZoom) il chiamante DEVE passare qui il suo `close`: un pop diretto
  /// salterebbe l'animazione di chiusura lasciando il trigger nascosto.
  final VoidCallback? onClose;

  const VehicleRegistrationPage({super.key, this.onClose});

  @override
  Widget build(BuildContext context) => _RegistrationBody(onClose: onClose);
}

class _RegistrationBody extends StatefulWidget {
  final VoidCallback? onClose;

  const _RegistrationBody({this.onClose});

  @override
  State<_RegistrationBody> createState() => _RegistrationBodyState();
}

class _RegistrationBodyState extends State<_RegistrationBody> {
  late final PageController _pageController;

  bool get _editing => context.read<VehicleRegistrationBloc>().isEditingVehicle;
  List<String> get _labels =>
      _editing ? const ['Foto', 'Dati', 'Lavori'] : _stepLabels;
  int _pageFor(int step) => _editing ? step ~/ 2 : step;

  void _closeNow({bool success = false}) {
    final onClose = widget.onClose;
    if (onClose != null) {
      onClose();
    } else if (context.read<VehicleRegistrationBloc>().editSession
        case final edit?) {
      final state = context.read<VehicleRegistrationBloc>().state;
      final photoPath = state.draft.fotoFile?.path;
      context.pop((
        detailsChanged: success,
        photoPath: photoPath == edit.vehicle.fotoPath ? null : photoPath,
      ));
    } else {
      context.pop(success);
    }
  }

  Future<void> _chiudi() async {
    final bloc = context.read<VehicleRegistrationBloc>();
    if (bloc.state.photoBusy ||
        bloc.state.lookupStatus == RegistrationLookupStatus.loading ||
        bloc.state.mechanicStatus == MechanicLookupStatus.loading ||
        bloc.state.status == RegistrationStatus.loading ||
        bloc.state.showsPhotoDialog) {
      return;
    }
    if (bloc.isEditingVehicle) {
      _closeNow(success: bloc.state.status == RegistrationStatus.completed);
      return;
    }
    if (bloc.state.status == RegistrationStatus.completed ||
        (bloc.state.currentStep == 0 &&
            bloc.state.draft.targa == null &&
            bloc.state.draft.fotoFile == null)) {
      _closeNow();
      return;
    }
    final action = await showVehicleRegistrationCloseDialog(context);
    if (!mounted || action == null) return;
    if (action == VehicleRegistrationCloseAction.discardDraft) {
      bloc.add(RegistrationDraftDiscarded());
    } else {
      bloc.add(RegistrationDraftSaveRequested());
    }
    _closeNow();
  }

  Future<void> _showLookupDialog(VehicleRegistrationState state) async {
    if (state.lookupStatus == RegistrationLookupStatus.partial) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded, color: Colors.amber),
          title: const Text('Dati recuperati parzialmente'),
          content: const Text(
            'Alcuni dati non sono disponibili. Controlla e completa i campi prima di continuare.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Visualizza dati'),
            ),
          ],
        ),
      );
      if (mounted) {
        context.read<VehicleRegistrationBloc>().add(LookupDialogAcknowledged());
      }
      return;
    }
    final failure = state.lookupFailure;
    if (state.lookupStatus != RegistrationLookupStatus.failure ||
        failure == null) {
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: Colors.redAccent),
        title: const Text('Dati non recuperati'),
        content: Text(failure.message),
        actions: [
          if (failure.isRetryable)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.read<VehicleRegistrationBloc>().add(
                  PlateSubmitted(targa: state.draft.targa ?? ''),
                );
              },
              child: const Text('Riprova'),
            ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<VehicleRegistrationBloc>().add(
                LookupClosedWithManualEntry(),
              );
            },
            child: const Text('Chiudi'),
          ),
        ],
      ),
    );
  }

  Future<void> _showMechanicDialog(VehicleRegistrationState state) async {
    if (state.mechanicStatus != MechanicLookupStatus.notFound &&
        state.mechanicStatus != MechanicLookupStatus.failure) {
      return;
    }
    await showAmStatusDialog<void>(
      context,
      icon: HugeIcons.strokeRoundedAlert02,
      iconColor: const Color(0xFFFFB020),
      title: 'Codice meccanico non valido',
      message:
          state.message ?? 'Controlla il codice inserito e prova nuovamente.',
      actions: [
        AmDialogAction(
          label: 'Chiudi',
          color: AmThemeColors.of(context).accent,
          filled: true,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  Future<void> _showRegistrationResult(VehicleRegistrationState state) async {
    if (state.status == RegistrationStatus.failure) {
      await showAmStatusDialog<void>(
        context,
        icon: HugeIcons.strokeRoundedAlert02,
        iconColor: const Color(0xFFFF453A),
        title: _editing
            ? 'Modifiche non salvate'
            : 'Registrazione non riuscita',
        message: state.message ?? 'Non e stato possibile salvare il veicolo.',
        actions: [
          AmDialogAction(
            label: 'Chiudi',
            color: const Color(0xFFFF453A),
            filled: true,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );
      return;
    }
    if (state.status != RegistrationStatus.completed) return;
    if (_editing) {
      _closeNow(success: true);
      return;
    }
    final closeRegistration = await showAmStatusDialog<bool>(
      context,
      icon: HugeIcons.strokeRoundedValidationApproval,
      iconColor: const Color(0xFF34C759),
      title: 'Veicolo registrato',
      message: state.photoWarning
          ? 'Il veicolo e stato salvato, ma la foto non e stata copiata. Potrai aggiungerla dalla dashboard.'
          : 'Dati, lavori iniziali e collegamento al meccanico sono stati salvati.',
      actions: [
        AmDialogAction(
          label: 'Chiudi',
          color: const Color(0xFF34C759),
          filled: true,
          onPressed: () {
            Navigator.pop(context, true);
          },
        ),
      ],
    );
    if (mounted && closeRegistration == true) {
      _closeNow(success: true);
    }
  }

  // GlobalKey tipizzate sullo State pubblico di ogni step: permettono alla
  // barra pulsanti FISSA (vive qui, non dentro i singoli step) di invocarne
  // il submit senza dover ricreare i bottoni ad ogni cambio pagina.
  final _mechanicKey = GlobalKey<MechanicStepViewState>();
  final _plateKey = GlobalKey<PlateStepViewState>();
  final _verifyKey = GlobalKey<VerifyStepViewState>();
  final _workLogKey = GlobalKey<WorkLogStepViewState>();

  List<Widget> _steps(EdgeInsets viewportPadding) => [
    PhotoStepView(viewportPadding: viewportPadding),
    if (!_editing)
      PlateStepView(key: _plateKey, viewportPadding: viewportPadding),
    VerifyStepView(
      key: _verifyKey,
      keepAlive: _editing,
      viewportPadding: viewportPadding,
    ),
    if (!_editing)
      MechanicStepView(key: _mechanicKey, viewportPadding: viewportPadding),
    WorkLogStepView(
      key: _workLogKey,
      editingExistingVehicle: _editing,
      viewportPadding: viewportPadding,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final initialStep = context
        .read<VehicleRegistrationBloc>()
        .state
        .currentStep;
    _pageController = PageController(initialPage: _pageFor(initialStep));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handleMainPressed(int step) {
    switch (step) {
      case 0:
        context.read<VehicleRegistrationBloc>().add(
          RegistrationPhotoContinued(),
        );
      case 1:
        _plateKey.currentState?.submit();
      case 2:
        _verifyKey.currentState?.submit();
      case 3:
        _mechanicKey.currentState?.submit();
      case 4:
        _workLogKey.currentState?.submit();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VehicleRegistrationBloc, VehicleRegistrationState>(
      listenWhen: (prev, curr) =>
          prev.currentStep != curr.currentStep ||
          prev.lookupStatus != curr.lookupStatus ||
          prev.mechanicStatus != curr.mechanicStatus ||
          prev.status != curr.status,
      listener: (context, state) async {
        final page = _pageFor(state.currentStep);
        if (_pageController.hasClients &&
            _pageController.page?.round() != page) {
          _pageController.animateToPage(
            page,
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeInOutCubic,
          );
        }
        await _showLookupDialog(state);
        if (!context.mounted) return;
        await _showMechanicDialog(state);
        if (!context.mounted) return;
        await _showRegistrationResult(state);
      },
      buildWhen: (prev, curr) =>
          prev.sourcePhoto != curr.sourcePhoto ||
          prev.photoBusy != curr.photoBusy ||
          prev.draft.fotoFile?.path != curr.draft.fotoFile?.path ||
          prev.status != curr.status ||
          prev.currentStep != curr.currentStep ||
          prev.mechanicStatus != curr.mechanicStatus ||
          prev.lookupStatus != curr.lookupStatus,
      builder: (context, state) {
        final colors = AmThemeColors.of(context);
        if (!_editing && state.status == RegistrationStatus.completed) {
          return Scaffold(
            backgroundColor: colors.background,
            body: _RegistrationCompletedView(
              onClose: () => _closeNow(success: true),
              photoWarning: state.photoWarning,
            ),
          );
        }
        final bloc = context.read<VehicleRegistrationBloc>();
        final page = _pageFor(state.currentStep);
        final showFooter = !state.isFirstStep || state.sourcePhoto == null;
        return PopScope<Object?>(
          canPop: !_editing,
          onPopInvokedWithResult: (didPop, _) {
            if (_editing && !didPop) _chiudi();
          },
          child: VehicleRegistrationScaffold(
            header: AmWizardAppBar(
              title: _editing ? 'MODIFICA VEICOLO' : 'REGISTRA VEICOLO',
              closeButton: true,
              backButtonKey: const Key(
                'vehicle-registration-wizard-back-frame',
              ),
              onBackPressed: _chiudi,
              bottom: AmWizardProgress(
                steps: _labels,
                currentStep: page,
                color: colors.accent,
                compact: true,
                indicatorAsset: 'lib/assets/icons/car_red.svg',
              ),
            ),
            bodyBuilder: (viewportPadding) => PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: _steps(viewportPadding),
            ),
            footer: showFooter
                ? VehicleRegistrationFooter(
                    showBack: page > 0,
                    label: _footerLabel(state),
                    loading:
                        state.photoBusy ||
                        state.status == RegistrationStatus.loading ||
                        state.mechanicStatus == MechanicLookupStatus.loading ||
                        (state.currentStep == 1 &&
                            state.lookupStatus ==
                                RegistrationLookupStatus.loading),
                    onBack: () => bloc.add(RegistrationStepBackPressed()),
                    onContinue: () => _handleMainPressed(state.currentStep),
                  )
                : null,
          ),
        );
      },
    );
  }

  String _footerLabel(VehicleRegistrationState state) =>
      switch (state.currentStep) {
        0 when state.draft.fotoFile != null => 'Continua con questa foto',
        0 when _editing => 'Continua',
        0 => 'Inserisci la targa a mano',
        1 => 'Trova veicolo',
        2 => 'Continua',
        3 => 'Collega meccanico',
        _ => _editing ? 'Salva' : 'Registra',
      };
}

class _RegistrationCompletedView extends StatelessWidget {
  final VoidCallback onClose;
  final bool photoWarning;

  const _RegistrationCompletedView({
    required this.onClose,
    required this.photoWarning,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const HugeIcon(
              icon: HugeIcons.strokeRoundedValidationApproval,
              color: Color(0xFF34C759),
              size: 64,
              strokeWidth: 2.2,
            ),
            const SizedBox(height: 20),
            Text(
              'Veicolo registrato',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              photoWarning
                  ? 'Il veicolo è salvato. Non è stato possibile copiare la foto: potrai aggiungerla dalla dashboard.'
                  : 'Dati, storico iniziale e collegamento al meccanico sono stati salvati.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: onClose,
              child: const Text(
                'Chiudi',
                style: TextStyle(color: Color(0xFF4A90E2)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
