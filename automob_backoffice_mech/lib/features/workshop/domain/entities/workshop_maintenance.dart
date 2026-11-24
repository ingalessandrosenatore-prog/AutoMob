import 'package:automob_work_log/maintenance.dart';
import 'package:equatable/equatable.dart';

final class WorkshopMaintenanceGroup extends Equatable {
  const WorkshopMaintenanceGroup({
    required this.type,
    required this.components,
  });

  final VehicleMaintenanceGroup type;
  final List<MaintenanceComponentKpi> components;

  int get pendingCount =>
      components.where((component) => component.alertPercentage == 0).length;

  @override
  List<Object?> get props => [type, components];
}

final class WorkshopLastService extends Equatable {
  const WorkshopLastService({this.km, this.date});

  final int? km;
  final DateTime? date;

  @override
  List<Object?> get props => [km, date];
}
