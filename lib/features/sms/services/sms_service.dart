import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:another_telephony/telephony.dart';

import '../../../core/permissions/app_permission.dart';
import '../../../core/permissions/permission_service.dart';
import '../domain/sms_send_result.dart';

final smsServiceProvider = Provider<SmsService>(
  (ref) => AnotherTelephonySmsService(
    ref.watch(permissionServiceProvider),
    Telephony.instance,
  ),
);

abstract class SmsService {
  Future<SmsSendResult> sendSMS(String phoneNumber, String message);
}

class AnotherTelephonySmsService implements SmsService {
  AnotherTelephonySmsService(this._permissionService, this._telephony);

  final PermissionService _permissionService;
  final Telephony _telephony;

  @override
  Future<SmsSendResult> sendSMS(String phoneNumber, String message) async {
    final trimmedPhoneNumber = phoneNumber.trim();
    final trimmedMessage = message.trim();

    if (trimmedPhoneNumber.isEmpty) {
      return const SmsSendResult.failure('Phone number is required.');
    }

    if (trimmedMessage.isEmpty) {
      return const SmsSendResult.failure('Message is required.');
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const SmsSendResult.failure(
        'SMS sending is only supported on Android devices.',
      );
    }

    final hasPermission = await _permissionService.request(AppPermission.sms);
    if (!hasPermission) {
      return const SmsSendResult.failure('SEND_SMS permission was denied.');
    }

    final isSmsCapable = await _telephony.isSmsCapable;
    if (isSmsCapable != true) {
      return const SmsSendResult.failure(
        'This device cannot send SMS messages.',
      );
    }

    try {
      await _telephony.sendSms(
        to: trimmedPhoneNumber,
        message: trimmedMessage,
        isMultipart: trimmedMessage.length > 160,
      );
      return const SmsSendResult.success();
    } catch (_) {
      return const SmsSendResult.failure('Failed to send SMS.');
    }
  }
}
