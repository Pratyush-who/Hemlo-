import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEFF8F9), Color(0xFFF3F7FB)],
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Build your status',
                  style: context.textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Pick a preset, tune the message, and launch it. Disabling stays on home for faster control.',
                  style: context.textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF5B6B75),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0F766E), Color(0xFF155E75)],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            statusState.hasActiveStatus
                                ? 'Current live status'
                                : 'Preview',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          setupState.selectedPreset.title,
                          style: context.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          setupState.customMessage.trim().isEmpty
                              ? setupState.selectedPreset.defaultMessage
                              : setupState.customMessage.trim(),
                          style: context.textTheme.bodyLarge?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Duration: ${_formatDurationOption(setupState.selectedDuration)}',
                          style: context.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        if (statusState.hasActiveStatus) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Live timer: ${_formatDuration(statusState.remainingTime)}',
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Choose a preset', style: context.textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(
                          'Start with a quick scenario, then customize the message below.',
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF60707A),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: statusPresets.map((preset) {
                            final isSelected =
                                setupState.selectedPreset.id == preset.id;
                            return ChoiceChip(
                              avatar: FaIcon(
                                _iconForPreset(preset.id),
                                size: 18,
                                color: isSelected
                                    ? context.colors.onPrimaryContainer
                                    : const Color(0xFF4F6270),
                              ),
                              label: Text(preset.title),
                              selected: isSelected,
                              onSelected: (_) => setupController.selectPreset(preset),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Message & timer', style: context.textTheme.titleLarge),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _messageController,
                          minLines: 3,
                          maxLines: 5,
                          onChanged: setupController.updateCustomMessage,
                          decoration: const InputDecoration(
                            labelText: 'Custom message',
                            hintText: 'Write the auto-reply message to send',
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<Duration>(
                          initialValue: setupState.selectedDuration,
                          decoration: const InputDecoration(
                            labelText: 'Duration',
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
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: () {
                            setupController.saveAndActivateStatus();
                            context.go(AppRoutes.home);
                          },
                          icon: const FaIcon(FontAwesomeIcons.rocket),
                          label: const Text('Save and activate'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.go(AppRoutes.home),
                        child: const Text('Back to home'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.go(AppRoutes.settings),
                        child: const Text('Open settings'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static IconData _iconForPreset(String id) {
    switch (id) {
      case 'driving':
        return FontAwesomeIcons.carSide;
      case 'meeting':
        return FontAwesomeIcons.userGroup;
      case 'sleeping':
        return FontAwesomeIcons.moon;
      default:
        return FontAwesomeIcons.circleDot;
    }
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
