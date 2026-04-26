import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import 'app_permission.dart';

final permissionServiceProvider = Provider<PermissionService>(
  (ref) => const PermissionService(),
);

class PermissionService {
  const PermissionService();

  static const essentialPermissions = <AppPermission>[
    AppPermission.phone,
    AppPermission.sms,
  ];

  Future<bool> request(AppPermission permission) async {
    final status = await _targetFor(permission).request();
    return status.isGranted;
  }

  Future<bool> isGranted(AppPermission permission) async {
    final status = await _targetFor(permission).status;
    return status.isGranted;
  }

  Future<Map<AppPermission, bool>> requestMany(
    Iterable<AppPermission> permissions,
  ) async {
    final results = <AppPermission, bool>{};

    for (final permission in permissions) {
      results[permission] = await request(permission);
    }

    return results;
  }

  Future<bool> hasAll(Iterable<AppPermission> permissions) async {
    for (final permission in permissions) {
      if (!await isGranted(permission)) {
        return false;
      }
    }

    return true;
  }

  Future<Map<AppPermission, bool>> ensureMany(
    Iterable<AppPermission> permissions,
  ) async {
    final results = <AppPermission, bool>{};
    final missingPermissions = <AppPermission>[];

    for (final permission in permissions) {
      final granted = await isGranted(permission);
      results[permission] = granted;

      if (!granted) {
        missingPermissions.add(permission);
      }
    }

    if (missingPermissions.isEmpty) {
      return results;
    }

    final requestedResults = await requestMany(missingPermissions);
    results.addAll(requestedResults);
    return results;
  }

  Permission _targetFor(AppPermission permission) {
    return switch (permission) {
      AppPermission.phone => Permission.phone,
      AppPermission.sms => Permission.sms,
    };
  }
}
