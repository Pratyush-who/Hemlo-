import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/status_model.dart';
import '../domain/status_preset.dart';
import 'status_controller.dart';

const statusPresets = <StatusPreset>[
  StatusPreset(
    id: 'driving',
    title: 'Driving',
    defaultMessage: 'Driving right now. I will reply when I stop.',
  ),
  StatusPreset(
    id: 'meeting',
    title: 'Meeting',
    defaultMessage: 'In a meeting. I will get back to you after it ends.',
  ),
  StatusPreset(
    id: 'sleeping',
    title: 'Sleeping',
    defaultMessage: 'Sleeping right now. I will reply when I am awake.',
  ),
];

const statusDurations = <Duration>[
  Duration(minutes: 30),
  Duration(hours: 1),
  Duration(hours: 2),
  Duration(hours: 8),
];

final statusSetupControllerProvider =
    StateNotifierProvider.autoDispose<StatusSetupController, StatusSetupState>(
  (ref) => StatusSetupController(ref.read(statusControllerProvider.notifier)),
);

class StatusSetupController extends StateNotifier<StatusSetupState> {
  StatusSetupController(this._statusController)
      : super(
          StatusSetupState(
            selectedPreset: statusPresets.first,
            customMessage: statusPresets.first.defaultMessage,
            selectedDuration: statusDurations[1],
          ),
        );

  final StatusController _statusController;

  void selectPreset(StatusPreset preset) {
    final shouldReplaceMessage = state.customMessage.isEmpty ||
        state.customMessage == state.selectedPreset.defaultMessage;

    state = state.copyWith(
      selectedPreset: preset,
      customMessage:
          shouldReplaceMessage ? preset.defaultMessage : state.customMessage,
    );
  }

  void updateCustomMessage(String message) {
    state = state.copyWith(customMessage: message);
  }

  void selectDuration(Duration duration) {
    state = state.copyWith(selectedDuration: duration);
  }

  void saveAndActivateStatus() {
    final message = state.customMessage.trim().isEmpty
        ? state.selectedPreset.defaultMessage
        : state.customMessage.trim();

    _statusController.activateStatus(
      StatusModel(
        id: state.selectedPreset.id,
        title: state.selectedPreset.title,
        message: message,
        duration: state.selectedDuration,
        isActive: true,
      ),
    );
  }
}

class StatusSetupState {
  const StatusSetupState({
    required this.selectedPreset,
    required this.customMessage,
    required this.selectedDuration,
  });

  final StatusPreset selectedPreset;
  final String customMessage;
  final Duration selectedDuration;

  StatusSetupState copyWith({
    StatusPreset? selectedPreset,
    String? customMessage,
    Duration? selectedDuration,
  }) {
    return StatusSetupState(
      selectedPreset: selectedPreset ?? this.selectedPreset,
      customMessage: customMessage ?? this.customMessage,
      selectedDuration: selectedDuration ?? this.selectedDuration,
    );
  }
}
