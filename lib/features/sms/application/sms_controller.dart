import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/app_permission.dart';
import '../../../core/permissions/permission_service.dart';
import '../services/sms_service.dart';

final smsControllerProvider =
    StateNotifierProvider.autoDispose<SmsController, SmsState>(
  (ref) => SmsController(
    ref.watch(permissionServiceProvider),
    ref.watch(smsServiceProvider),
  ),
);

class SmsController extends StateNotifier<SmsState> {
  SmsController(this._permissionService, this._smsService)
      : super(const SmsState());

  final PermissionService _permissionService;
  final SmsService _smsService;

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

  void updatePhoneNumber(String value) {
    state = state.copyWith(phoneNumber: value);
  }

  Future<void> sendSMS() async {
    state = state.copyWith(
      isSending: true,
      sendError: null,
      sendSuccess: false,
    );

    final result = await _smsService.sendSMS(
      state.phoneNumber,
      state.draftMessage,
    );

    state = state.copyWith(
      isSending: false,
      sendError: result.errorMessage,
      sendSuccess: result.isSuccess,
    );
  }
}

class SmsState {
  const SmsState({
    this.isLoading = false,
    this.isSending = false,
    this.permissionGranted,
    this.phoneNumber = '',
    this.draftMessage = '',
    this.sendSuccess = false,
    this.sendError,
  });

  final bool isLoading;
  final bool isSending;
  final bool? permissionGranted;
  final String phoneNumber;
  final String draftMessage;
  final bool sendSuccess;
  final String? sendError;

  SmsState copyWith({
    bool? isLoading,
    bool? isSending,
    Object? permissionGranted = _sentinel,
    String? phoneNumber,
    String? draftMessage,
    bool? sendSuccess,
    Object? sendError = _sentinel,
  }) {
    return SmsState(
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      permissionGranted: permissionGranted == _sentinel
          ? this.permissionGranted
          : permissionGranted as bool?,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      draftMessage: draftMessage ?? this.draftMessage,
      sendSuccess: sendSuccess ?? this.sendSuccess,
      sendError: sendError == _sentinel ? this.sendError : sendError as String?,
    );
  }
}

const _sentinel = Object();
