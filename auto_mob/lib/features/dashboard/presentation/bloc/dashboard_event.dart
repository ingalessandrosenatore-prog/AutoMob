import 'dart:io';

import 'package:equatable/equatable.dart';

import '../../domain/entities/maintenance_cost_period.dart';

sealed class DashboardEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

/// Carica (o ricarica) tutti i dati visualizzati nella dashboard.
/// Per ora: solo i veicoli. In futuro qui aggiungeremo KPI, prossime scadenze, alert ecc.
class LoadDashboardData extends DashboardEvent {}

class DashboardPageChanged extends DashboardEvent {
  final int newIndex;
  DashboardPageChanged(this.newIndex);
}

class WorkshopPageChanged extends DashboardEvent {
  WorkshopPageChanged({required this.vehicleId, required this.index});

  final String vehicleId;
  final int index;

  @override
  List<Object?> get props => [vehicleId, index];
}

/// Pull-to-refresh esplicito: ricarica i veicoli SENZA passare per
/// DashboardLoading, cosi' vehicles/kpis restano visibili durante il
/// refresh invece di far comparire il pop-up di caricamento a tutto schermo.
class DashboardRefreshRequested extends DashboardEvent {}

class DashboardVehiclePhotoChanged extends DashboardEvent {
  DashboardVehiclePhotoChanged(this.vehicleId, this.path);

  final String vehicleId;
  final String path;

  @override
  List<Object?> get props => [vehicleId, path];
}

class DashboardVehicleRemoved extends DashboardEvent {
  DashboardVehicleRemoved(this.vehicleId);
  final String vehicleId;

  @override
  List<Object?> get props => [vehicleId];
}

/// Richiesta di aggiornare la foto del veicolo (menu "MODIFICA FOTO" sulla
/// card veicolo). Ricarica la dashboard al termine se il salvataggio riesce.
class VehiclePhotoUpdateRequested extends DashboardEvent {
  final String targa;
  final File foto;

  VehiclePhotoUpdateRequested({required this.targa, required this.foto});

  @override
  List<Object?> get props => [targa, foto.path];
}

class DashboardCostPeriodChanged extends DashboardEvent {
  DashboardCostPeriodChanged(this.period);

  final MaintenanceCostPeriod period;

  @override
  List<Object?> get props => [period];
}

class FutureWorkDoneRequested extends DashboardEvent {
  FutureWorkDoneRequested(this.recordId);
  final String recordId;
  @override
  List<Object> get props => [recordId];
}

/// The WorkLog route saved the work and completed the selected reports.
class FutureWorkResolvedWithWork extends DashboardEvent {
  FutureWorkResolvedWithWork(this.recordIds);
  final List<String> recordIds;
  @override
  List<Object> get props => [recordIds];
}
