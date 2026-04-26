import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/router/app_router.dart';
import '../core/theme/app_theme.dart';
import '../features/call_handler/services/call_auto_reply_service.dart';
import 'startup_permission_gate.dart';

class HemloApp extends ConsumerWidget {
  const HemloApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    ref.watch(callAutoReplyServiceProvider);

    return MaterialApp.router(
      title: 'Hemlo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) => StartupPermissionGate(
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
