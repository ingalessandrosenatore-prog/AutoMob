import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../features/dashboard/presentation/bloc/dashboard_event.dart';
import '../../features/dashboard/presentation/bloc/dashboard_state.dart';

/// Bridges the two independent presentation flows at the composition root.
class DashboardStartup extends ChangeNotifier {
  DashboardStartup(this._dashboard, {required VoidCallback reset})
    : _reset = reset;

  final DashboardBloc Function() _dashboard;
  final VoidCallback _reset;
  StreamSubscription<DashboardState>? _subscription;
  DashboardBloc? _active;
  String? _ownerId;

  DashboardState? get state => _active?.state;

  void onAuthState(AuthState auth) {
    if (auth is AuthAuthenticated) {
      if (_ownerId == auth.user.id) return;
      unawaited(_subscription?.cancel());
      if (_ownerId != null) _reset();
      final bloc = _dashboard();
      _active = bloc;
      _ownerId = auth.user.id;
      _subscription = bloc.stream.listen((_) => notifyListeners());
      if (bloc.state is DashboardInitial || bloc.state is DashboardError) {
        bloc.add(LoadDashboardData());
      }
      notifyListeners();
    } else if (auth is AuthUnauthenticated || auth is AuthLoggedOut) {
      unawaited(_subscription?.cancel());
      _subscription = null;
      _active = null;
      _ownerId = null;
      _reset();
      notifyListeners();
    }
  }

  void retry() {
    final bloc = _active;
    if (bloc != null && !bloc.isClosed && bloc.state is DashboardError) {
      bloc.add(LoadDashboardData());
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
