import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/status_model.dart';

final statusControllerProvider =
    StateNotifierProvider<StatusController, StatusState>(
  (ref) => StatusController(),
);

class StatusController extends StateNotifier<StatusState> {
  StatusController() : super(StatusState.initial()) {
    _restoreState();
  }

  Timer? _timer;
  DateTime? _expiresAt;

  static const _autoReplyEnabledKey = 'status.autoReplyEnabled';
  static const _activeStatusKey = 'status.activeStatus';
  static const _expiresAtKey = 'status.expiresAt';

  void activateStatus(StatusModel status) {
    _timer?.cancel();
    _expiresAt = DateTime.now().add(status.duration);

    state = state.copyWith(
      activeStatus: status.copyWith(isActive: true),
      remainingTime: status.duration,
    );

    unawaited(_persistState());
    _startTimer();
  }

  void updateMessage(String message) {
    final activeStatus = state.activeStatus;
    if (activeStatus == null) {
      return;
    }

    state = state.copyWith(
      activeStatus: activeStatus.copyWith(message: message),
    );
    unawaited(_persistState());
  }

  void deactivateStatus() {
    _timer?.cancel();
    _expiresAt = null;

    final activeStatus = state.activeStatus;
    state = state.copyWith(
      activeStatus: activeStatus?.copyWith(isActive: false),
      remainingTime: Duration.zero,
      clearActiveStatus: true,
    );
    unawaited(_persistState());
  }

  void setAutoReplyEnabled(bool isEnabled) {
    state = state.copyWith(autoReplyEnabled: isEnabled);
    unawaited(_persistState());
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final activeStatus = state.activeStatus;
      final expiresAt = _expiresAt;

      if (activeStatus == null || expiresAt == null) {
        deactivateStatus();
        return;
      }

      final remainingTime = expiresAt.difference(DateTime.now());

      if (remainingTime <= const Duration(seconds: 1)) {
        deactivateStatus();
        return;
      }

      state = state.copyWith(
        remainingTime: remainingTime - const Duration(seconds: 1),
      );
    });
  }

  Future<void> _restoreState() async {
    final preferences = await SharedPreferences.getInstance();
    final autoReplyEnabled =
        preferences.getBool(_autoReplyEnabledKey) ?? false;
    final activeStatusJson = preferences.getString(_activeStatusKey);
    final expiresAtMs = preferences.getInt(_expiresAtKey);

    StatusModel? activeStatus;
    Duration remainingTime = Duration.zero;

    if (activeStatusJson != null && expiresAtMs != null) {
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(expiresAtMs);
      final now = DateTime.now();

      if (expiresAt.isAfter(now)) {
        activeStatus = StatusModel.fromJson(activeStatusJson);
        remainingTime = expiresAt.difference(now);
        _expiresAt = expiresAt;
      } else {
        await preferences.remove(_activeStatusKey);
        await preferences.remove(_expiresAtKey);
      }
    }

    state = state.copyWith(
      autoReplyEnabled: autoReplyEnabled,
      activeStatus: activeStatus,
      remainingTime: remainingTime,
      clearActiveStatus: activeStatus == null,
    );

    if (activeStatus != null) {
      _startTimer();
    }
  }

  Future<void> _persistState() async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.setBool(_autoReplyEnabledKey, state.autoReplyEnabled);

    final activeStatus = state.activeStatus;
    final expiresAt = _expiresAt;

    if (state.hasActiveStatus && activeStatus != null && expiresAt != null) {
      await preferences.setString(_activeStatusKey, activeStatus.toJson());
      await preferences.setInt(
        _expiresAtKey,
        expiresAt.millisecondsSinceEpoch,
      );
      return;
    }

    await preferences.remove(_activeStatusKey);
    await preferences.remove(_expiresAtKey);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class StatusState {
  const StatusState({
    required this.autoReplyEnabled,
    required this.activeStatus,
    required this.remainingTime,
  });

  factory StatusState.initial() {
    return const StatusState(
      autoReplyEnabled: false,
      activeStatus: null,
      remainingTime: Duration.zero,
    );
  }

  final bool autoReplyEnabled;
  final StatusModel? activeStatus;
  final Duration remainingTime;

  bool get hasActiveStatus => activeStatus?.isActive ?? false;

  StatusState copyWith({
    bool? autoReplyEnabled,
    StatusModel? activeStatus,
    Duration? remainingTime,
    bool clearActiveStatus = false,
  }) {
    return StatusState(
      autoReplyEnabled: autoReplyEnabled ?? this.autoReplyEnabled,
      activeStatus: clearActiveStatus ? null : (activeStatus ?? this.activeStatus),
      remainingTime: remainingTime ?? this.remainingTime,
    );
  }
}
