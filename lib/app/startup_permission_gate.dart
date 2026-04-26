import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/permissions/permission_service.dart';

enum StartupPermissionStatus {
  idle,
  checking,
  granted,
  denied,
}

class StartupPermissionGate extends ConsumerStatefulWidget {
  const StartupPermissionGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<StartupPermissionGate> createState() =>
      _StartupPermissionGateState();
}

class _StartupPermissionGateState extends ConsumerState<StartupPermissionGate> {
  StartupPermissionStatus _status = StartupPermissionStatus.idle;
  bool _isPermissionSheetVisible = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_ensurePermissions);
  }

  Future<void> _ensurePermissions() async {
    if (!mounted || _status == StartupPermissionStatus.checking) {
      return;
    }

    setState(() {
      _status = StartupPermissionStatus.checking;
    });

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _markGranted();
      return;
    }

    final permissionService = ref.read(permissionServiceProvider);
    final hasAllPermissions = await permissionService.hasAll(
      PermissionService.essentialPermissions,
    );

    if (hasAllPermissions) {
      _markGranted();
      return;
    }

    final requestResults = await permissionService.ensureMany(
      PermissionService.essentialPermissions,
    );
    final allGranted = PermissionService.essentialPermissions.every(
      (permission) => requestResults[permission] == true,
    );

    if (allGranted) {
      _markGranted();
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _status = StartupPermissionStatus.denied;
    });

    _showPermissionSheet();
  }

  void _markGranted() {
    if (!mounted) {
      return;
    }

    setState(() {
      _status = StartupPermissionStatus.granted;
    });

    _dismissPermissionSheetIfNeeded();
  }

  Future<void> _showPermissionSheet() async {
    if (!mounted || _isPermissionSheetVisible) {
      return;
    }

    _isPermissionSheetVisible = true;

    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      builder: (context) {
        return _PermissionDeniedSheet(
          onGrantPermissions: () async {
            Navigator.of(context).pop();
            await _ensurePermissions();
          },
          onOpenSettings: () async {
            await openAppSettings();
          },
        );
      },
    );

    _isPermissionSheetVisible = false;

    if (!mounted) {
      return;
    }

    if (_status == StartupPermissionStatus.denied) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showPermissionSheet();
      });
    }
  }

  void _dismissPermissionSheetIfNeeded() {
    if (!_isPermissionSheetVisible || !mounted) {
      return;
    }

    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_status == StartupPermissionStatus.checking)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }
}

class _PermissionDeniedSheet extends StatelessWidget {
  const _PermissionDeniedSheet({
    required this.onGrantPermissions,
    required this.onOpenSettings,
  });

  final Future<void> Function() onGrantPermissions;
  final Future<void> Function() onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Permissions required',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Phone and SMS permissions are required for Hemlo to work properly. If they stay denied, the app will feel broken.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Needed right now'),
                SizedBox(height: 8),
                Text('• Phone permission'),
                Text('• SMS permission'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onGrantPermissions,
              child: const Text('Grant permissions'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onOpenSettings,
              child: const Text('Open app settings'),
            ),
          ),
        ],
      ),
    );
  }
}
