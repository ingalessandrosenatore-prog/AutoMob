import 'dart:io';

import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../domain/entities/registration_photo.dart';
import '../../bloc/vehicle_registration_bloc.dart';
import '../../bloc/vehicle_registration_event.dart';
import '../../bloc/vehicle_registration_state.dart';
import '../../../../../core/widgets/vehicle_photo_geometry.dart';
import 'vehicle_photo_crop_editor.dart';

class PhotoStepView extends StatelessWidget {
  const PhotoStepView({super.key, this.viewportPadding = EdgeInsets.zero});

  final EdgeInsets viewportPadding;

  Future<void> _confirm(BuildContext context, String plate) async {
    final bloc = context.read<VehicleRegistrationBloc>();
    final colors = AmThemeColors.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final accepted = await showAmStatusDialog<bool>(
      context,
      icon: HugeIcons.strokeRoundedValidationApproval,
      iconColor: colors.accent,
      title: 'Targa rilevata',
      message: 'Il veicolo è targato $plate?',
      actionsAxis: Axis.vertical,
      actions: [
        AmDialogAction(
          label: 'Sì, cerca veicolo',
          color: colors.accent,
          filled: true,
          onPressed: () => navigator.pop(true),
        ),
        AmDialogAction(
          label: 'No, inserisci targa',
          color: colors.accent,
          onPressed: () => navigator.pop(false),
        ),
      ],
    );
    if (!bloc.isClosed) {
      bloc.add(RegistrationPhotoContinued(confirmPlate: accepted == true));
    }
  }

  Future<void> _showUnreadable(BuildContext context) async {
    final bloc = context.read<VehicleRegistrationBloc>();
    final navigator = Navigator.of(context, rootNavigator: true);
    final colors = AmThemeColors.of(context);
    await showAmStatusDialog<void>(
      context,
      icon: HugeIcons.strokeRoundedAlert02,
      iconColor: colors.accent,
      title: 'Impossibile trovare la targa',
      message: 'Puoi continuare con questa foto e inserire la targa a mano.',
      actions: [
        AmDialogAction(
          label: 'Continua',
          color: colors.accent,
          filled: true,
          onPressed: () => navigator.pop(),
        ),
      ],
    );
    if (!bloc.isClosed) bloc.add(RegistrationPhotoContinued());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VehicleRegistrationBloc, VehicleRegistrationState>(
      listenWhen: (previous, current) =>
          previous.photoStatus != current.photoStatus &&
          current.showsPhotoDialog,
      listener: (context, state) {
        final plate = state.detectedPlate;
        if (state.photoStatus == RegistrationPhotoStatus.confirm &&
            plate != null) {
          _confirm(context, plate);
        } else {
          _showUnreadable(context);
        }
      },
      builder: (context, state) {
        final bloc = context.read<VehicleRegistrationBloc>();
        final source = state.sourcePhoto;
        final scanning = state.photoStatus == RegistrationPhotoStatus.scanning;
        final saving = state.photoStatus == RegistrationPhotoStatus.saving;
        if (state.lookupStatus == RegistrationLookupStatus.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (source != null) {
          return Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  viewportPadding.top + 8,
                  20,
                  4,
                ),
                child: Text(
                  state.message ??
                      (bloc.isEditingVehicle
                          ? 'Sposta e ingrandisci la foto.'
                          : 'Sposta e ingrandisci la foto. Tieni la targa nella cornice.'),
                  textAlign: TextAlign.center,
                ),
              ),
              VehiclePhotoCropEditor(
                key: ValueKey(source.path),
                photo: source,
                scanning: scanning,
                saving: saving,
                onSave: (crop) => bloc.add(RegistrationCropSaved(crop)),
                onChangePhoto: state.photoBusy || state.showsPhotoDialog
                    ? null
                    : () => bloc.add(
                        RegistrationPhotoRequested(
                          RegistrationPhotoSource.gallery,
                        ),
                      ),
              ),
            ],
          );
        }
        return _PhotoSourceActions(
          saved: state.draft.fotoFile,
          busy: state.photoBusy,
          message: state.message,
          editing: bloc.isEditingVehicle,
          viewportPadding: viewportPadding,
        );
      },
    );
  }
}

class _PhotoSourceActions extends StatelessWidget {
  const _PhotoSourceActions({
    required this.saved,
    required this.busy,
    this.message,
    required this.editing,
    required this.viewportPadding,
  });

  final File? saved;
  final bool busy;
  final String? message;
  final EdgeInsets viewportPadding;
  final bool editing;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<VehicleRegistrationBloc>();
    final colors = AmThemeColors.of(context);
    final photo = saved;
    return ListView(
      padding:
          viewportPadding +
          const EdgeInsets.symmetric(
            horizontal:
                VehiclePhotoGeometry.cardPadding +
                VehiclePhotoGeometry.surfacePadding,
            vertical: 24,
          ),
      children: [
        Text(
          'Foto del veicolo',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message ??
              (editing
                  ? 'Scegli una nuova foto per la scheda.'
                  : 'Inquadra l’auto con la targa ben visibile.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textSecondary, fontSize: 14),
        ),
        if (photo != null) ...[
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final target = VehiclePhotoGeometry.dashboardPhotoSize(
                MediaQuery.sizeOf(context).width,
              );
              return AspectRatio(
                aspectRatio: target.aspectRatio,
                child: ClipPath(
                  clipper: ShapeBorderClipper(
                    shape: VehiclePhotoGeometry.topShape(
                      constraints.maxWidth / target.width,
                    ),
                  ),
                  child: Image.file(
                    photo,
                    key: ValueKey(photo.path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 24),
        IgnorePointer(
          ignoring: busy,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: _PhotoSourceButton(
                  label: 'Scatta foto',
                  icon: HugeIcons.strokeRoundedCamera01,
                  onPressed: () => bloc.add(
                    RegistrationPhotoRequested(RegistrationPhotoSource.camera),
                  ),
                ),
              ),
              Expanded(
                child: _PhotoSourceButton(
                  label: 'Prendi dalla galleria',
                  icon: HugeIcons.strokeRoundedAlbum02,
                  onPressed: () => bloc.add(
                    RegistrationPhotoRequested(RegistrationPhotoSource.gallery),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PhotoSourceButton extends StatelessWidget {
  const _PhotoSourceButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final List<List> icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    const size = AmControlMetrics.minimumTouchTarget;
    return Column(
      children: [
        AmIconButton(
          width: size,
          height: size,
          radius: size / 2,
          backgroundColor: colors.surface,
          borderColor: colors.border,
          showShadow: false,
          shadowColor: colors.shadow,
          iconColor: colors.accent,
          icon: icon,
          iconSize: AmControlMetrics.circularButtonIconSize,
          tooltip: label,
          onPressed: onPressed,
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
