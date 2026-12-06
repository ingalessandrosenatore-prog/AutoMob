import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/vehicle.dart';
import '../../domain/usecases/remove_vehicle.dart';

sealed class VehicleRemovalState {
  const VehicleRemovalState();
}

final class VehicleRemovalReady extends VehicleRemovalState {
  const VehicleRemovalReady();
}

final class VehicleRemovalLoading extends VehicleRemovalState {
  const VehicleRemovalLoading();
}

final class VehicleRemovalDone extends VehicleRemovalState {
  const VehicleRemovalDone();
}

final class VehicleRemovalFailed extends VehicleRemovalState {
  const VehicleRemovalFailed(this.message);
  final String message;
}

class VehicleRemovalCubit extends Cubit<VehicleRemovalState> {
  VehicleRemovalCubit(this._removeVehicle, this.vehicle)
    : super(const VehicleRemovalReady());

  final RemoveVehicle _removeVehicle;
  final Vehicle vehicle;

  Future<void> confirm() async {
    if (state is VehicleRemovalLoading || state is VehicleRemovalDone) return;
    emit(const VehicleRemovalLoading());
    final result = await _removeVehicle(
      vehicleId: vehicle.id,
      plate: vehicle.plate,
    );
    if (isClosed) return;
    result.fold(
      (failure) => emit(VehicleRemovalFailed(failure.message)),
      (_) => emit(const VehicleRemovalDone()),
    );
  }
}
