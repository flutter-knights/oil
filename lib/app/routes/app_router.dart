import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/dependency_injection.dart';
import '../../features/backup/view/widgets/backup_card.dart';
import '../../features/debts/view/opening_debt_view.dart';
import '../../features/debts/view_model/opening_debt_cubit.dart';
import '../../features/debts/view/debts_view.dart';
import '../../features/debts/view/statement_view.dart';
import '../../features/debts/view_model/debts_cubit.dart';
import '../../features/debts/view_model/statement_cubit.dart';
import '../../features/export/view/widgets/export_card.dart';
import '../../features/export/view_model/export_cubit.dart';
import '../../features/home/view/home_view.dart';
import '../../features/home/view_model/home_cubit.dart';
import '../../features/products/view/new_product_view.dart';
import '../../features/products/view/products_view.dart';
import '../../features/products/view/edit_product_view.dart';
import '../../features/products/view/recount_view.dart';
import '../../features/products/view/restock_view.dart';
import '../../features/products/view_model/edit_product_cubit.dart';
import '../../features/products/view_model/recount_cubit.dart';
import '../../features/products/view_model/new_product_cubit.dart';
import '../../features/products/view_model/products_cubit.dart';
import '../../features/products/view_model/restock_cubit.dart';
import '../../features/profits/view/profits_view.dart';
import '../../features/profits/view_model/profits_cubit.dart';
import '../../features/sales/view/invoice_view.dart';
import '../../features/sales/view/new_reminder_view.dart';
import '../../features/sales/view/new_sale_view.dart';
import '../../features/sales/view/reminders_view.dart';
import '../../features/sales/view/sales_view.dart';
import '../../features/sales/view/widgets/reminders_card.dart';
import '../../features/sales/view_model/invoice_cubit.dart';
import '../../features/sales/view_model/new_reminder_cubit.dart';
import '../../features/sales/view_model/new_sale_cubit.dart';
import '../../features/sales/view_model/sales_cubit.dart';
import '../../features/settings/view/settings_view.dart';
import '../../features/suppliers/view/supplier_view.dart';
import '../../features/suppliers/view/suppliers_view.dart';
import '../../features/suppliers/view_model/supplier_cubit.dart';
import '../../features/suppliers/view_model/suppliers_cubit.dart';
import '../gallery/gallery_view.dart';
import '../widgets/main_nav_scaffold.dart';
import 'app_routes.dart';
import 'route_error_view.dart';

abstract final class AppRouter {
  static final router = create();

  static GoRouter create() => GoRouter(
    navigatorKey: GlobalKey(debugLabel: 'root'),
    initialLocation: AppRoutes.homePath,
    debugLogDiagnostics: kDebugMode,
    errorPageBuilder: (context, state) => _page(state, const RouteErrorView()),
    routes: [
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.galleryPath,
          pageBuilder: (context, state) => _page(state, const GalleryView()),
        ),
      GoRoute(
        path: AppRoutes.newProductPath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) => sl<NewProductCubit>()..start(),
            child: const NewProductView(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.restockPath,
        redirect: (context, state) =>
            state.extra is int ? null : AppRoutes.productsPath,
        pageBuilder: (context, state) {
          final id = state.extra as int;
          return _page(
            state,
            BlocProvider(
              create: (_) => sl<RestockCubit>()..load(id),
              child: RestockView(id: id),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.editProductPath,
        redirect: (context, state) =>
            state.extra is int ? null : AppRoutes.productsPath,
        pageBuilder: (context, state) {
          final id = state.extra as int;
          return _page(
            state,
            BlocProvider(
              create: (_) => sl<EditProductCubit>()..load(id),
              child: EditProductView(id: id),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.recountPath,
        redirect: (context, state) =>
            state.extra is int ? null : AppRoutes.productsPath,
        pageBuilder: (context, state) {
          final id = state.extra as int;
          return _page(
            state,
            BlocProvider(
              create: (_) => sl<RecountCubit>()..load(id),
              child: RecountView(id: id),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.newSalePath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) =>
                sl<NewSaleCubit>()..start(day: state.extra as DateTime?),
            child: const NewSaleView(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.invoicePath,
        redirect: (context, state) =>
            state.extra is int ? null : AppRoutes.salesPath,
        pageBuilder: (context, state) {
          final id = state.extra as int;
          return _page(
            state,
            BlocProvider(
              create: (_) => sl<InvoiceCubit>()..load(id),
              child: InvoiceView(id: id),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.openingDebtPath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) => sl<OpeningDebtCubit>()..start(),
            child: const OpeningDebtView(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.customerStatementPath,
        redirect: (context, state) =>
            state.extra is int ? null : AppRoutes.debtsPath,
        pageBuilder: (context, state) {
          final id = state.extra as int;
          return _page(
            state,
            BlocProvider(
              create: (_) => sl<StatementCubit>()..watch(id),
              child: StatementView(id: id),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.profitsPath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) => sl<ProfitsCubit>()..watch(),
            child: const ProfitsView(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.oilRemindersPath,
        pageBuilder: (context, state) => _page(state, const RemindersView()),
      ),
      GoRoute(
        path: AppRoutes.newReminderPath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) =>
                sl<NewReminderCubit>()..start(customerId: state.extra as int?),
            child: const NewReminderView(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.suppliersPath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) => sl<SuppliersCubit>()..watch(),
            child: const SuppliersView(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.supplierPath,
        redirect: (context, state) =>
            state.extra is int ? null : AppRoutes.debtsPath,
        pageBuilder: (context, state) {
          final id = state.extra as int;
          return _page(
            state,
            BlocProvider(
              create: (_) => sl<SupplierCubit>()..watch(id),
              child: SupplierView(id: id),
            ),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) =>
            _page(state, MainNavScaffold(navigationShell: navigationShell)),
        branches: [
          _branch(
            'home',
            AppRoutes.homePath,
            BlocProvider(
              create: (_) => sl<HomeCubit>()..watch(),
              child: const HomeView(
                remindersCard: RemindersCard(),
                settledRemindersCard: RemindersCard(settled: true),
              ),
            ),
          ),
          _branch(
            'sales',
            AppRoutes.salesPath,
            BlocProvider(
              create: (_) => sl<SalesCubit>()..watch(),
              child: const SalesView(),
            ),
          ),
          _branch(
            'products',
            AppRoutes.productsPath,
            BlocProvider(
              create: (_) => sl<ProductsCubit>()..watch(),
              child: const ProductsView(),
            ),
          ),
          _branch(
            'debts',
            AppRoutes.debtsPath,
            BlocProvider(
              create: (_) => sl<DebtsCubit>()..watch(),
              child: const DebtsView(),
            ),
          ),
          _branch(
            'settings',
            AppRoutes.settingsPath,
            SettingsView(
              extraCards: [
                const BackupCard(),
                BlocProvider(
                  create: (_) => sl<ExportCubit>(),
                  child: const ExportCard(),
                ),
              ],
            ),
          ),
        ],
      ),
    ],
  );

  static StatefulShellBranch _branch(String name, String path, Widget view) {
    return StatefulShellBranch(
      navigatorKey: GlobalKey(debugLabel: name),
      routes: [
        GoRoute(
          path: path,
          pageBuilder: (context, state) => _page(state, view),
        ),
      ],
    );
  }

  static Page<void> _page(GoRouterState state, Widget child) {
    return MaterialPage(key: state.pageKey, child: child);
  }
}
