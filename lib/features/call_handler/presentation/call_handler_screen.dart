import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/context_extensions.dart';
import '../application/call_handler_controller.dart';

class CallHandlerScreen extends ConsumerWidget {
  const CallHandlerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(callHandlerControllerProvider);
    final controller = ref.read(callHandlerControllerProvider.notifier);

    final permissionText = switch (state.permissionGranted) {
      true => 'Phone permission granted.',
      false => 'Phone permission denied.',
      null => 'Phone permission not requested yet.',
    };

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.callHandlerFeatureTitle)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Call handling module', style: context.textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text(
                  'Own interceptors, repositories, and platform integrations can stay scoped to this feature.',
                ),
                const SizedBox(height: 16),
                Text(permissionText),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: state.isLoading
                      ? null
                      : controller.requestPhonePermission,
                  child: Text(
                    state.isLoading ? 'Requesting...' : 'Request phone permission',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
