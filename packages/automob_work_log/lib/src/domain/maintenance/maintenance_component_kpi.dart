import 'package:equatable/equatable.dart';

class MaintenanceComponentKpi extends Equatable {
  const MaintenanceComponentKpi({
    required this.label,
    required this.percentage,
    this.remainingKm,
    this.dueDate,
    this.parts = const [],
  });

  final String label;
  final double? percentage;
  final int? remainingKm;
  final DateTime? dueDate;
  final List<MaintenanceComponentKpi> parts;

  double? get alertPercentage => parts.fold<double?>(percentage, (
    lowest,
    part,
  ) {
    final value = part.alertPercentage;
    return value != null && (lowest == null || value < lowest) ? value : lowest;
  });

  @override
  List<Object?> get props => [label, percentage, remainingKm, dueDate, parts];
}
