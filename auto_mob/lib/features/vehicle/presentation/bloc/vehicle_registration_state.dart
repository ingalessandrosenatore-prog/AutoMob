import 'package:equatable/equatable.dart';

import '../../domain/entities/registration_photo.dart';
import '../../domain/entities/vehicle_draft.dart';
import '../../domain/failures/vehicle_lookup_failure.dart';

enum RegistrationLookupStatus { idle, loading, complete, partial, failure }

enum MechanicLookupStatus { idle, loading, found, notFound, failure }

enum RegistrationPhotoStatus {
  idle,
  picking,
  framing,
  scanning,
  saving,
  confirm,
  unreadable,
}

enum RegistrationStatus { idle, loading, completed, failure }

class VehicleRegistrationState extends Equatable {
  final int currentStep;
  final VehicleDraft draft;
  final RegistrationLookupStatus lookupStatus;
  final MechanicLookupStatus mechanicStatus;
  final RegistrationStatus status;
  final VehicleLookupFailure? lookupFailure;
  final String? message;
  final bool photoWarning;

  final RegistrationPhotoStatus photoStatus;
  final RegistrationPhoto? sourcePhoto;
  final String? detectedPlate;

  bool get photoBusy =>
      photoStatus == RegistrationPhotoStatus.picking ||
      photoStatus == RegistrationPhotoStatus.scanning ||
      photoStatus == RegistrationPhotoStatus.saving;

  bool get showsPhotoDialog =>
      photoStatus == RegistrationPhotoStatus.confirm ||
      photoStatus == RegistrationPhotoStatus.unreadable;

  static const int totalSteps = 5;

  const VehicleRegistrationState({
    this.currentStep = 0,
    this.draft = const VehicleDraft(),
    this.lookupStatus = RegistrationLookupStatus.idle,
    this.mechanicStatus = MechanicLookupStatus.idle,
    this.status = RegistrationStatus.idle,
    this.lookupFailure,
    this.message,
    this.photoWarning = false,
    this.photoStatus = RegistrationPhotoStatus.idle,
    this.sourcePhoto,
    this.detectedPlate,
  });

  bool get isFirstStep => currentStep == 0;
  bool get isLastStep => currentStep == totalSteps - 1;

  VehicleRegistrationState copyWith({
    int? currentStep,
    VehicleDraft? draft,
    RegistrationLookupStatus? lookupStatus,
    MechanicLookupStatus? mechanicStatus,
    RegistrationStatus? status,
    VehicleLookupFailure? lookupFailure,
    bool clearLookupFailure = false,
    String? message,
    bool clearMessage = false,
    bool? photoWarning,
    RegistrationPhotoStatus? photoStatus,
    RegistrationPhoto? sourcePhoto,
    String? detectedPlate,
    bool clearPhotoSelection = false,
  }) => VehicleRegistrationState(
    currentStep: currentStep ?? this.currentStep,
    draft: draft ?? this.draft,
    lookupStatus: lookupStatus ?? this.lookupStatus,
    mechanicStatus: mechanicStatus ?? this.mechanicStatus,
    status: status ?? this.status,
    lookupFailure: clearLookupFailure
        ? null
        : lookupFailure ?? this.lookupFailure,
    message: clearMessage ? null : message ?? this.message,
    photoWarning: photoWarning ?? this.photoWarning,
    photoStatus: photoStatus ?? this.photoStatus,
    sourcePhoto: clearPhotoSelection ? null : sourcePhoto ?? this.sourcePhoto,
    detectedPlate: clearPhotoSelection
        ? null
        : detectedPlate ?? this.detectedPlate,
  );

  @override
  List<Object?> get props => [
    currentStep,
    draft,
    lookupStatus,
    mechanicStatus,
    status,
    lookupFailure,
    message,
    photoWarning,
    photoStatus,
    sourcePhoto,
    detectedPlate,
  ];
}
