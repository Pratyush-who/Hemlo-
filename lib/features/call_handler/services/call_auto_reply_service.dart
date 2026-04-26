import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phone_state/phone_state.dart';

import '../../sms/services/sms_service.dart';
import '../../status/application/status_controller.dart';

final callAutoReplyServiceProvider = Provider<CallAutoReplyService>((ref) {
  final service = CallAutoReplyService(
    ref,
    ref.read(smsServiceProvider),
  )..start();

  ref.onDispose(service.dispose);
  return service;
});

class CallAutoReplyService {
  CallAutoReplyService(this._ref, this._smsService);

  final Ref _ref;
  final SmsService _smsService;

  StreamSubscription<PhoneState>? _phoneStateSubscription;
  String? _lastPhoneNumber;
  bool _callInProgress = false;
  bool _autoReplySentForCurrentCall = false;

  void start() {
    _phoneStateSubscription ??= PhoneState.stream.listen(_onPhoneStateChanged);
  }

  Future<void> _onPhoneStateChanged(PhoneState phoneState) async {
    final number = phoneState.number?.trim();
    if (number != null && number.isNotEmpty) {
      _lastPhoneNumber = number;
    }

    switch (phoneState.status) {
      case PhoneStateStatus.CALL_INCOMING:
      case PhoneStateStatus.CALL_STARTED:
      case PhoneStateStatus.CALL_OUTGOING:
        _callInProgress = true;
        _autoReplySentForCurrentCall = false;
        return;
      case PhoneStateStatus.CALL_ENDED:
        if (!_callInProgress || _autoReplySentForCurrentCall) {
          _resetCallSession();
          return;
        }

        await _sendAutoReplyIfEligible();
        _autoReplySentForCurrentCall = true;
        _resetCallSession();
        return;
      case PhoneStateStatus.NOTHING:
        return;
    }
  }

  Future<void> _sendAutoReplyIfEligible() async {
    final statusState = _ref.read(statusControllerProvider);
    final phoneNumber = _lastPhoneNumber;

    if (!statusState.autoReplyEnabled || !statusState.hasActiveStatus) {
      return;
    }

    if (phoneNumber == null || phoneNumber.isEmpty) {
      debugPrint(
        'CallAutoReplyService: caller number unavailable; skipping auto-reply.',
      );
      return;
    }

    final message = statusState.activeStatus?.message.trim();
    if (message == null || message.isEmpty) {
      return;
    }

    final result = await _smsService.sendSMS(phoneNumber, message);
    if (!result.isSuccess) {
      debugPrint(
        'CallAutoReplyService: failed to send auto-reply: ${result.errorMessage}',
      );
    }
  }

  void _resetCallSession() {
    _callInProgress = false;
    _lastPhoneNumber = null;
  }

  void dispose() {
    _phoneStateSubscription?.cancel();
    _phoneStateSubscription = null;
  }
}
