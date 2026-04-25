import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/context_extensions.dart';
import '../application/status_controller.dart';

class StatusScreen extends ConsumerWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(statusControllerProvider);
    final controller = ref.read(statusControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.statusFeatureTitle)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.isConnected ? 'Connected' : 'Disconnected',
                      style: context.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(state.statusMessage),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                controller.updateConnection(!state.isConnected);
                controller.updateMessage(
                  state.isConnected
                      ? 'Services paused for background changes.'
                      : 'Core services are ready for call and SMS modules.',
                );
              },
              child: const Text('Toggle Service Status'),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.callHandler),
                  child: const Text(AppConstants.callHandlerFeatureTitle),
                ),
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.sms),
                  child: const Text(AppConstants.smsFeatureTitle),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
