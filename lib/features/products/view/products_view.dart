import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../model/product.dart';
import '../view_model/products_cubit.dart';
import '../view_model/products_state.dart';
import 'widgets/product_actions_sheet.dart';
import 'widgets/product_tile.dart';
import 'widgets/stop_product_sheet.dart';
import 'widgets/stopped_products_section.dart';

class ProductsView extends StatelessWidget {
  const ProductsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ProductsCubit>();
    return BlocListener<ProductsCubit, ProductsState>(
      listenWhen: (previous, current) =>
          current is ProductsLoaded &&
          current.write !=
              (previous is ProductsLoaded ? previous.write : ProductWrite.idle),
      listener: (context, state) {
        if (state is! ProductsLoaded) return;
        switch (state.write) {
          case ProductWrite.stopped:
            CustomSnackBar.showSuccess(context, message: l10n.productStopped);
          case ProductWrite.reactivated:
            CustomSnackBar.showSuccess(
              context,
              message: l10n.productReactivated,
            );
          case ProductWrite.failed:
            CustomSnackBar.showError(
              context,
              message: state.writeFailure?.localized(l10n) ?? l10n.genericError,
            );
          case ProductWrite.idle || ProductWrite.inProgress:
            break;
        }
      },
      child: AppScaffold(
        title: l10n.navProducts,
        actions: [
          CustomElevatedButton(
            size: ButtonSize.compact,
            icon: AppIcons.add,
            onPressed: () => context.push(AppRoutes.newProductPath),
            child: Text(l10n.newProduct),
          ),
        ],
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.s16,
                AppSpacing.s12,
                AppSpacing.s16,
                AppSpacing.s4,
              ),
              child: AppSearchBar(
                hintText: l10n.productsSearchHint,
                onChanged: cubit.search,
              ),
            ),
            Expanded(
              child: BlocBuilder<ProductsCubit, ProductsState>(
                buildWhen: (previous, current) =>
                    previous is! ProductsLoaded ||
                    current is! ProductsLoaded ||
                    previous.active != current.active ||
                    previous.stopped != current.stopped ||
                    previous.query != current.query,
                builder: (context, state) => switch (state) {
                  ProductsLoading() => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  ProductsError(:final failure) => ScrollableCenter(
                    child: CustomErrorView(
                      message: failure.localized(l10n),
                      onRetry: cubit.watch,
                    ),
                  ),
                  ProductsLoaded() => _ProductsList(state: state),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductsList extends StatelessWidget {
  final ProductsLoaded state;

  const _ProductsList({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (state.active.isEmpty && state.stopped.isEmpty) {
      return ScrollableCenter(
        child: state.query.isEmpty
            ? CustomEmptyView(
                title: l10n.productsEmpty,
                icon: AppIcons.products,
                action: CustomElevatedButton(
                  icon: AppIcons.add,
                  onPressed: () => context.push(AppRoutes.newProductPath),
                  child: Text(l10n.newProduct),
                ),
              )
            : CustomEmptyView(title: l10n.noResults, icon: AppIcons.search),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          if (state.active.isNotEmpty)
            DividedList(
              children: [
                for (final product in state.active)
                  ProductTile(
                    product: product,
                    onMenu: () => _openActions(context, product),
                  ),
              ],
            ),
          if (state.stopped.isNotEmpty)
            StoppedProductsSection(
              stopped: state.stopped,
              onMenu: (product) => _openActions(context, product),
            ),
        ],
      ),
    );
  }

  Future<void> _openActions(BuildContext context, Product product) async {
    final action = await showProductActionsSheet(context, product);
    if (action == null || !context.mounted) return;
    switch (action) {
      case ProductAction.edit:
        context.push(AppRoutes.editProductPath, extra: product.id);
      case ProductAction.restock:
        context.push(AppRoutes.restockPath, extra: product.id);
      case ProductAction.recount:
        context.push(AppRoutes.recountPath, extra: product.id);
      case ProductAction.stop:
        await _confirmStop(context, product);
      case ProductAction.reactivate:
        context.read<ProductsCubit>().reactivate(product.id);
    }
  }

  Future<void> _confirmStop(BuildContext context, Product product) async {
    final stop = await showStopProductSheet(context, product);
    if (stop == true && context.mounted) {
      context.read<ProductsCubit>().stop(product.id);
    }
  }
}
