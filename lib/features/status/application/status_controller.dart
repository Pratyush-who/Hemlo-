import 'package:flutter_riverpod/flutter_riverpod.dart';

final statusControllerProvider =
    StateNotifierProvider<StatusController, StatusState>(
  (ref) => StatusController(),
);

class StatusController extends StateNotifier<StatusState> {
  StatusController() : super(const StatusState());

  void updateConnection(bool isConnected) {
    state = state.copyWith(isConnected: isConnected);
  }

  void updateMessage(String message) {
    state = state.copyWith(statusMessage: message);
  }
}

class StatusState {
  const StatusState({
    this.isConnected = false,
    this.statusMessage = 'Waiting for service initialization',
  });

  final bool isConnected;
  final String statusMessage;

  StatusState copyWith({
    bool? isConnected,
    String? statusMessage,
  }) {
    return StatusState(
      isConnected: isConnected ?? this.isConnected,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}
