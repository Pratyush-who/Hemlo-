import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/context_extensions.dart';
import '../application/sms_controller.dart';

class SmsScreen extends ConsumerWidget {
  const SmsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(smsControllerProvider);
    final controller = ref.read(smsControllerProvider.notifier);

    final permissionText = switch (state.permissionGranted) {
      true => 'SMS permission granted.',
      false => 'SMS permission denied.',
      null => 'SMS permission not requested yet.',
    };

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.smsFeatureTitle)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SMS module', style: context.textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text(
                  'Message parsing, inbox sync, and send flows can evolve here without coupling to other features.',
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: controller.updatePhoneNumber,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    hintText: 'Enter the recipient number',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: controller.updateDraft,
                  decoration: const InputDecoration(
                    labelText: 'Draft message',
                    hintText: 'Type an outgoing SMS template',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  state.draftMessage.isEmpty
                      ? 'No draft prepared.'
                      : 'Current draft: ${state.draftMessage}',
                  style: context.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Text(permissionText),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed:
                      state.isLoading ? null : controller.requestSmsPermission,
                  child: Text(
                    state.isLoading ? 'Requesting...' : 'Request SMS permission',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: state.isSending ? null : controller.sendSMS,
                  child: Text(state.isSending ? 'Sending...' : 'Send SMS'),
                ),
                if (state.sendError != null) ...[
                  const SizedBox(height: 12),
                  Text(state.sendError!, style: context.textTheme.bodyMedium),
                ] else if (state.sendSuccess) ...[
                  const SizedBox(height: 12),
                  Text('SMS sent successfully.', style: context.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
