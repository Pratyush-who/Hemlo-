import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/call_handler/presentation/call_handler_screen.dart';
import '../../features/sms/presentation/sms_screen.dart';
import '../../features/status/presentation/status_screen.dart';
import 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.status,
    routes: [
      GoRoute(
        path: AppRoutes.status,
        builder: (context, state) => const StatusScreen(),
      ),
      GoRoute(
        path: AppRoutes.callHandler,
        builder: (context, state) => const CallHandlerScreen(),
      ),
      GoRoute(
        path: AppRoutes.sms,
        builder: (context, state) => const SmsScreen(),
      ),
    ],
  );
});
