import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/app_permission.dart';
import '../../../core/permissions/permission_service.dart';

final callHandlerControllerProvider = StateNotifierProvider.autoDispose<
    CallHandlerController, CallHandlerState>(
  (ref) => CallHandlerController(ref.watch(permissionServiceProvider)),
);

class CallHandlerController extends StateNotifier<CallHandlerState> {
  CallHandlerController(this._permissionService)
      : super(const CallHandlerState());

  final PermissionService _permissionService;

  Future<void> requestPhonePermission() async {
    state = state.copyWith(isLoading: true, permissionGranted: null);

    final granted = await _permissionService.request(AppPermission.phone);

    state = state.copyWith(
      isLoading: false,
      permissionGranted: granted,
    );
  }
}

class CallHandlerState {
  const CallHandlerState({
    this.isLoading = false,
    this.permissionGranted,
  });

  final bool isLoading;
  final bool? permissionGranted;

  CallHandlerState copyWith({
    bool? isLoading,
    Object? permissionGranted = _sentinel,
  }) {
    return CallHandlerState(
      isLoading: isLoading ?? this.isLoading,
      permissionGranted: permissionGranted == _sentinel
          ? this.permissionGranted
          : permissionGranted as bool?,
    );
  }
}

const _sentinel = Object();
