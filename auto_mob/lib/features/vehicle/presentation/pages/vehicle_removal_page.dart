import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';

import '../bloc/vehicle_removal_cubit.dart';

class VehicleRemovalPage extends StatelessWidget {
  const VehicleRemovalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    final cubit = context.read<VehicleRemovalCubit>();
    final vehicle = cubit.vehicle;
    return BlocConsumer<VehicleRemovalCubit, VehicleRemovalState>(
      listener: (context, state) {
        if (state is VehicleRemovalDone) context.pop(true);
      },
      builder: (context, state) {
        final busy =
            state is VehicleRemovalLoading || state is VehicleRemovalDone;
        return PopScope<bool>(
          canPop: !busy,
          child: Center(
            child: AmStatusDialog(
              icon: HugeIcons.strokeRoundedAlert02,
              iconColor: colors.danger,
              title: busy ? 'Rimozione in corso' : 'Rimuovi veicolo',
              message: switch (state) {
                VehicleRemovalFailed(:final message) => message,
                _ when busy => null,
                _ =>
                  'Vuoi rimuovere ${vehicle.brand} ${vehicle.model} (${vehicle.plate.toUpperCase()})? '
                      'Lo storico, i lavori pianificati e le spese associate verranno eliminati.',
              },
              showSpinner: busy,
              actionsAxis: Axis.vertical,
              actions: busy
                  ? const []
                  : [
                      AmDialogAction(
                        label: state is VehicleRemovalFailed
                            ? 'Riprova'
                            : 'Sì, rimuovi',
                        color: colors.danger,
                        filled: true,
                        onPressed: cubit.confirm,
                      ),
                      AmDialogAction(
                        label: 'No, annulla',
                        color: colors.accent,
                        onPressed: () => context.pop(false),
                      ),
                    ],
            ),
          ),
        );
      },
    );
  }
}
