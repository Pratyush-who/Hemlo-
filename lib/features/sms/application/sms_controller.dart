import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/app_permission.dart';
import '../../../core/permissions/permission_service.dart';

final smsControllerProvider =
    StateNotifierProvider.autoDispose<SmsController, SmsState>(
  (ref) => SmsController(ref.watch(permissionServiceProvider)),
);

class SmsController extends StateNotifier<SmsState> {
  SmsController(this._permissionService) : super(const SmsState());

  final PermissionService _permissionService;

  Future<void> requestSmsPermission() async {
    state = state.copyWith(isLoading: true, permissionGranted: null);

    final granted = await _permissionService.request(AppPermission.sms);

    state = state.copyWith(
      isLoading: false,
      permissionGranted: granted,
    );
  }

  void updateDraft(String value) {
    state = state.copyWith(draftMessage: value);
  }
}

class SmsState {
  const SmsState({
    this.isLoading = false,
    this.permissionGranted,
    this.draftMessage = '',
  });

  final bool isLoading;
  final bool? permissionGranted;
  final String draftMessage;

  SmsState copyWith({
    bool? isLoading,
    Object? permissionGranted = _sentinel,
    String? draftMessage,
  }) {
    return SmsState(
      isLoading: isLoading ?? this.isLoading,
      permissionGranted: permissionGranted == _sentinel
          ? this.permissionGranted
          : permissionGranted as bool?,
      draftMessage: draftMessage ?? this.draftMessage,
    );
  }
}

const _sentinel = Object();
