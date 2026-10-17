import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/presentation/utils/url_launching.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/whatsapp.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_badge.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_icon_button.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../settings/view_model/settings_cubit.dart';
import '../model/statement.dart';
import '../view_model/statement_cubit.dart';
import '../view_model/statement_state.dart';
import 'widgets/collection_sheet.dart';
import 'widgets/debt_text.dart';
import 'widgets/deferred_invoice_card.dart';

class StatementView extends StatelessWidget {
  final int id;

  const StatementView({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<StatementCubit, StatementState>(
      builder: (context, state) {
        final customer = state is StatementLoaded
            ? state.statement.customer
            : null;
        final phone = customer?.phone;
        final number = whatsappNumber(phone);
        return AppScaffold(
          title: customer?.name ?? l10n.statementTitle,
          subtitle: phone == null ? null : AppFormat.isolate(phone),
          actions: [
            if (phone != null)
              CustomIconButton(
                icon: AppIcons.phone,
                tooltip: l10n.callCustomer,
                onTap: () =>
                    launchExternalUri(context, Uri(scheme: 'tel', path: phone)),
              ),
            if (state is StatementLoaded &&
                number != null &&
                state.statement.remaining.piasters > 0)
              CustomIconButton(
                icon: AppIcons.message,
                tooltip: l10n.whatsapp,
                onTap: () => _sendWhatsapp(context, number, state.statement),
              ),
          ],
          body: switch (state) {
            StatementLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            StatementError(:final failure) => ScrollableCenter(
              child: CustomErrorView(
                message: failure.localized(l10n),
                onRetry: () => context.read<StatementCubit>().watch(id),
              ),
            ),
            StatementLoaded() => _StatementBody(state: state),
          },
        );
      },
    );
  }
}

class _StatementBody extends StatelessWidget {
  final StatementLoaded state;

  const _StatementBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = context.locale;
    final scheme = context.colorScheme;
    final grey = TS.regular12.copyWith(color: scheme.onSurfaceVariant);
    final StatementLoaded(:statement, :today) = state;
    final lastPayment = statement.lastPaymentText(l10n, languageCode, today);
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.statementOwes, style: grey),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: MoneyText(
                            statement.remaining,
                            size: MoneySize.xxl,
                            tone: AppTone.danger,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          l10n.openInvoiceCount(statement.open.length),
                          style: TS.medium12.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (lastPayment != null) Text(lastPayment, style: grey),
                      ],
                    ),
                  ],
                ),
                if (statement.remaining.piasters > 0)
                  CustomElevatedButton(
                    icon: AppIcons.add,
                    size: ButtonSize.xl,
                    width: double.infinity,
                    onPressed: () => _record(context, state),
                    child: Text(l10n.recordPayment),
                  ),
                if (statement.open.length > 1)
                  Text(
                    l10n.allocationRule,
                    textAlign: TextAlign.center,
                    style: grey,
                  ),
              ],
            ),
          ),
          if (statement.open.isNotEmpty)
            _section(SectionHeader(title: l10n.openInvoicesHeader), [
              for (final invoice in statement.open)
                DeferredInvoiceCard(
                  invoice: invoice,
                  today: today,
                  onTap: () => _openInvoice(context, invoice.id),
                ),
            ]),
          if (statement.paidOff.isNotEmpty)
            _section(SectionHeader(title: l10n.paidOffHeader), [
              DividedList(
                children: [
                  for (final invoice in statement.paidOff)
                    AppListTile(
                      title: l10n.invoiceTitle(invoice.id),
                      subtitle: invoice.paidOffSubtitle(l10n, languageCode),
                      trailing: CustomBadge(
                        text: l10n.saleBadgePaidOff,
                        tone: AppTone.success,
                      ),
                      onTap: () => _openInvoice(context, invoice.id),
                      showChevron: false,
                    ),
                ],
              ),
            ]),
          if (statement.payments.isNotEmpty)
            _section(SectionHeader(title: l10n.paymentsHeader), [
              DividedList(
                children: [
                  for (final payment in statement.payments)
                    MergeSemantics(
                      child: AppListTile(
                        title: payment.title(l10n, languageCode, today),
                        subtitle: payment.allocationsLine(l10n),
                      ),
                    ),
                ],
              ),
            ]),
        ],
      ),
    );
  }

  Widget _section(Widget header, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.s8,
    children: [header, ...children],
  );

  void _openInvoice(BuildContext context, int id) =>
      context.push(AppRoutes.invoicePath, extra: id);
}

Future<void> _record(BuildContext context, StatementLoaded state) async {
  final outcome = await showCollectionSheet(
    context,
    statement: state.statement,
    today: state.today,
  );
  if (outcome == null || !context.mounted) return;
  CustomSnackBar.showSuccess(
    context,
    message: collectionMessage(context.l10n, outcome.amount, outcome.closed),
  );
}

Future<void> _sendWhatsapp(
  BuildContext context,
  String number,
  Statement statement,
) {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final shopName =
      context.read<SettingsCubit>().state.settings?.shopName ?? ar.appTitle;
  return launchExternalUri(
    context,
    whatsappUri(number, statement.whatsappMessage(ar, shopName)),
  );
}
