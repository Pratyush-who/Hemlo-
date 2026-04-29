import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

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

    final statusTitle =
        state.hasActiveStatus ? activeStatus!.title : 'Ready for your next status';
    final statusMessage = state.hasActiveStatus
        ? activeStatus!.message
        : 'Create a quick auto-reply setup for driving, meetings, sleep, or anything custom.';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hemlo'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: _StatusPill(
                label: state.autoReplyEnabled ? 'Auto-reply on' : 'Auto-reply off',
                icon: state.autoReplyEnabled
                    ? FontAwesomeIcons.boltLightning
                    : FontAwesomeIcons.pause,
                color: state.autoReplyEnabled
                    ? context.colors.primaryContainer
                    : const Color(0xFFE7EDF2),
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE8F7F8), Color(0xFFF3F7FB), Color(0xFFF8FBFD)],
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
                  'Auto-reply dashboard',
                  style: context.textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Keep status control fast, visible, and one tap away.',
                  style: context.textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF5B6B75),
                  ),
                ),
                const SizedBox(height: 24),
                _HeroStatusCard(
                  isActive: state.hasActiveStatus,
                  statusTitle: statusTitle,
                  statusMessage: statusMessage,
                  remainingTimeLabel: _formatDuration(state.remainingTime),
                  onSetStatus: () => context.go(AppRoutes.status),
                  onDisable: state.hasActiveStatus ? controller.deactivateStatus : null,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        icon: FontAwesomeIcons.clock,
                        title: state.hasActiveStatus ? 'Time left' : 'Status timer',
                        value: state.hasActiveStatus
                            ? _formatDuration(state.remainingTime)
                            : 'Not running',
                        tone: const Color(0xFFD9F2F4),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _MetricCard(
                        icon: FontAwesomeIcons.solidCommentDots,
                        title: 'Auto-reply',
                        value: state.autoReplyEnabled ? 'Enabled' : 'Disabled',
                        tone: const Color(0xFFFFE8C9),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Quick controls', style: context.textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(
                          'Core controls stay on home so you do not have to dive into setup just to pause things.',
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF60707A),
                          ),
                        ),
                        const SizedBox(height: 18),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Enable auto-reply engine'),
                          subtitle: const Text(
                            'Lets Hemlo answer incoming calls and messages using the active status.',
                          ),
                          value: state.autoReplyEnabled,
                          onChanged: controller.setAutoReplyEnabled,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => context.go(AppRoutes.status),
                                icon: const FaIcon(FontAwesomeIcons.wandMagicSparkles),
                                label: Text(
                                  state.hasActiveStatus ? 'Edit status' : 'Create status',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => context.go(AppRoutes.settings),
                                icon: const FaIcon(FontAwesomeIcons.sliders),
                                label: const Text('Settings'),
                              ),
                            ),
                          ],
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
                        Text('How it flows', style: context.textTheme.titleLarge),
                        const SizedBox(height: 16),
                        const _FlowStep(
                          index: '01',
                          title: 'Pick a preset',
                          description: 'Choose driving, meeting, sleeping, or make your own.',
                        ),
                        const SizedBox(height: 14),
                        const _FlowStep(
                          index: '02',
                          title: 'Activate it',
                          description: 'Start the timer and make the reply message live immediately.',
                        ),
                        const SizedBox(height: 14),
                        const _FlowStep(
                          index: '03',
                          title: 'Disable from home',
                          description: 'Stop the active status directly here when you are done.',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }

    return '$minutes:$seconds';
  }
}

class _HeroStatusCard extends StatelessWidget {
  const _HeroStatusCard({
    required this.isActive,
    required this.statusTitle,
    required this.statusMessage,
    required this.remainingTimeLabel,
    required this.onSetStatus,
    required this.onDisable,
  });

  final bool isActive;
  final String statusTitle;
  final String statusMessage;
  final String remainingTimeLabel;
  final VoidCallback onSetStatus;
  final VoidCallback? onDisable;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isActive
              ? const [Color(0xFF0F766E), Color(0xFF1D4ED8)]
              : const [Color(0xFF16324F), Color(0xFF2B516A)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220F172A),
            blurRadius: 26,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatusPill(
              label: isActive ? 'Status live' : 'No active status',
              icon: isActive
                  ? FontAwesomeIcons.satelliteDish
                  : FontAwesomeIcons.moon,
              color: Colors.white.withValues(alpha: 0.16),
              foregroundColor: Colors.white,
            ),
            const SizedBox(height: 18),
            Text(
              statusTitle,
              style: context.textTheme.headlineSmall?.copyWith(
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              statusMessage,
              style: context.textTheme.bodyLarge?.copyWith(
                color: Colors.white.withValues(alpha: 0.88),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 18),
            if (isActive)
              Text(
                'Remaining time: $remainingTimeLabel',
                style: context.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                ),
              )
            else
              Text(
                'Set a status once and manage it from this screen.',
                style: context.textTheme.titleMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF12344D),
                    ),
                    onPressed: onSetStatus,
                    icon: const FaIcon(FontAwesomeIcons.solidCompass),
                    label: Text(isActive ? 'Change status' : 'Set status'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.38),
                      ),
                    ),
                    onPressed: onDisable,
                    icon: const FaIcon(FontAwesomeIcons.powerOff),
                    label: const Text('Disable now'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.tone,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tone,
                borderRadius: BorderRadius.circular(14),
              ),
              child: FaIcon(icon, color: const Color(0xFF14344A), size: 18),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: context.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF63727C),
              ),
            ),
            const SizedBox(height: 6),
            Text(value, style: context.textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

class _FlowStep extends StatelessWidget {
  const _FlowStep({
    required this.index,
    required this.title,
    required this.description,
  });

  final String index;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFE4F7F3),
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: Text(
            index,
            style: const TextStyle(
              color: Color(0xFF0B6B61),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                description,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF5F6E78),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.icon,
    required this.color,
    this.foregroundColor = const Color(0xFF18364A),
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FaIcon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
