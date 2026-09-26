import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/locale_info.dart';
import '../../core/widgets/custom_error_view.dart';
import '../../core/widgets/details_screen_scaffold.dart';
import '../../core/widgets/scrollable_center.dart';
import 'app_routes.dart';

class RouteErrorView extends StatelessWidget {
  const RouteErrorView({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailsScreenScaffold(
      title: context.l10n.appTitle,
      body: ScrollableCenter(
        child: CustomErrorView(
          message: context.l10n.genericError,
          onRetry: () => context.go(AppRoutes.homePath),
        ),
      ),
    );
  }
}
