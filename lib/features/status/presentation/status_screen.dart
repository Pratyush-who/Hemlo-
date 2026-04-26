import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/utils/context_extensions.dart';
import '../application/status_setup_controller.dart';
import '../application/status_controller.dart';

class StatusSetupScreen extends ConsumerStatefulWidget {
  const StatusSetupScreen({super.key});

  @override
  ConsumerState<StatusSetupScreen> createState() => _StatusSetupScreenState();
}

class _StatusSetupScreenState extends ConsumerState<StatusSetupScreen> {
  late final TextEditingController _messageController;

  @override
  void initState() {
    super.initState();
    final setupState = ref.read(statusSetupControllerProvider);
    _messageController = TextEditingController(text: setupState.customMessage);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statusState = ref.watch(statusControllerProvider);
    final setupState = ref.watch(statusSetupControllerProvider);
    final setupController = ref.read(statusSetupControllerProvider.notifier);

    if (_messageController.text != setupState.customMessage) {
      _messageController.value = TextEditingValue(
        text: setupState.customMessage,
        selection: TextSelection.collapsed(
          offset: setupState.customMessage.length,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Status Setup')),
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
                      statusState.hasActiveStatus
                          ? statusState.activeStatus!.title
                          : 'No active status',
                      style: context.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      statusState.hasActiveStatus
                          ? statusState.activeStatus!.message
                          : 'Pick a status preset below.',
                    ),
                    if (statusState.hasActiveStatus) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Remaining time: ${_formatDuration(statusState.remainingTime)}',
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Predefined statuses', style: context.textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: statusPresets.map((preset) {
                return ChoiceChip(
                  label: Text(preset.title),
                  selected: setupState.selectedPreset.id == preset.id,
                  onSelected: (_) => setupController.selectPreset(preset),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _messageController,
              onChanged: setupController.updateCustomMessage,
              decoration: const InputDecoration(
                labelText: 'Custom message',
                hintText: 'Write the auto-reply message to send',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Duration>(
              initialValue: setupState.selectedDuration,
              decoration: const InputDecoration(
                labelText: 'Duration',
                border: OutlineInputBorder(),
              ),
              items: statusDurations.map((duration) {
                return DropdownMenuItem<Duration>(
                  value: duration,
                  child: Text(_formatDurationOption(duration)),
                );
              }).toList(),
              onChanged: (duration) {
                if (duration != null) {
                  setupController.selectDuration(duration);
                }
              },
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                setupController.saveAndActivateStatus();
                context.go(AppRoutes.home);
              },
              child: const Text('Save + Activate status'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: statusState.hasActiveStatus
                  ? ref.read(statusControllerProvider.notifier).deactivateStatus
                  : null,
              child: const Text('Deactivate status'),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.home),
                  child: const Text('Back to home'),
                ),
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.settings),
                  child: const Text('Open settings'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }

    return '$minutes:$seconds';
  }

  String _formatDurationOption(Duration duration) {
    if (duration.inHours >= 1 && duration.inMinutes.remainder(60) == 0) {
      final hours = duration.inHours;
      return hours == 1 ? '1 hour' : '$hours hours';
    }

    return '${duration.inMinutes} minutes';
  }
}
