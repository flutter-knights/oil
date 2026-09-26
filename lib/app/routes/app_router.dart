import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/view/home_view.dart';
import 'app_routes.dart';

abstract final class AppRouter {
  static final router = GoRouter(
    initialLocation: AppRoutes.homePath,
    debugLogDiagnostics: kDebugMode,
    routes: [
      GoRoute(
        path: AppRoutes.homePath,
        builder: (context, state) => const HomeView(),
      ),
    ],
  );
}
