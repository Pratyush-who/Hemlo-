import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/context_extensions.dart';
import '../../status/application/status_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(statusControllerProvider);
    final controller = ref.read(statusControllerProvider.notifier);

    final activeStatus = state.activeStatus;
    final remainingTime = state.remainingTime;
    final remainingTimeLabel = _formatDuration(remainingTime);
    final statusTitle =
        state.hasActiveStatus ? activeStatus!.title : 'No active status';
    final statusMessage = state.hasActiveStatus
        ? activeStatus!.message
        : 'Set a status to enable auto-reply handling.';

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Current Status', style: context.textTheme.headlineSmall),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusTitle,
                      style: context.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(statusMessage),
                    if (state.hasActiveStatus) ...[
                      const SizedBox(height: 12),
                      Text('Remaining time: $remainingTimeLabel'),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.go(AppRoutes.status),
              child: const Text('Set Status'),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-reply'),
              value: state.autoReplyEnabled,
              onChanged: controller.setAutoReplyEnabled,
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go(AppRoutes.settings),
              child: const Text('Open settings'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
