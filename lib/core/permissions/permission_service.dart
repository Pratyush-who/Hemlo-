import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import 'app_permission.dart';

final permissionServiceProvider = Provider<PermissionService>(
  (ref) => const PermissionService(),
);

class PermissionService {
  const PermissionService();

  Future<bool> request(AppPermission permission) async {
    final target = switch (permission) {
      AppPermission.phone => Permission.phone,
      AppPermission.sms => Permission.sms,
    };

    final status = await target.request();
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
}
