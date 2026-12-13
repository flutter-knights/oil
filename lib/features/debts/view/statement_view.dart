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
import '../../../core/presentation/utils/whatsapp_sending.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/choice_chips.dart';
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
import '../model/payment.dart';
import '../model/statement.dart';
import '../view_model/statement_cubit.dart';
import '../view_model/statement_state.dart';
import 'statement/statement_pdf.dart';
import 'widgets/collection_sheet.dart';
import 'widgets/debt_text.dart';
import 'widgets/deferred_invoice_card.dart';
import 'widgets/statement_send_sheet.dart';
import 'widgets/void_collection_sheet.dart';

class StatementView extends StatelessWidget {
  final int id;

  const StatementView({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<StatementCubit, StatementState>(
      listenWhen: (previous, current) =>
          previous is StatementLoaded &&
          current is StatementLoaded &&
          previous.send != current.send,
      listener: (context, state) {
        if (state is! StatementLoaded) return;
        switch (state.send) {
          case StatementSend.ready:
            _sendPdf(context, state);
          case StatementSend.failed:
            CustomSnackBar.showError(
              context,
              message: state.sendFailure!.localized(context.l10n),
            );
          case StatementSend.idle:
          case StatementSend.inProgress:
            break;
        }
      },
      builder: (context, state) {
        final customer = state is StatementLoaded
            ? state.statement.customer
            : null;
        final phone = customer?.phone;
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
            if (state is StatementLoaded) ...[
              CustomIconButton(
                icon: AppIcons.droplet,
                tooltip: l10n.reminderAdd,
                onTap: () => context.push(AppRoutes.newReminderPath, extra: id),
              ),
              CustomIconButton(
                icon: AppIcons.whatsapp,
                tooltip: l10n.whatsapp,
                style: CustomIconButtonStyle.filled,
                tone: AppTone.success,
                onTap: state.isSending ? null : () => _choose(context, state),
              ),
            ],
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
            _OpenInvoices(
              statement: statement,
              today: today,
              onOpen: (id) => _openInvoice(context, id),
            ),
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
                    _PaymentRow(
                      payment: payment,
                      title: payment.title(l10n, languageCode, today),
                      onVoid: payment.isCollection && !payment.isVoided
                          ? () =>
                                _openVoidCollection(context, payment, statement)
                          : null,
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

  Future<void> _openVoidCollection(
    BuildContext context,
    Payment payment,
    Statement statement,
  ) async {
    final voided = await showVoidCollectionSheet(
      context,
      payment: payment,
      statement: statement,
      today: state.today,
    );
    if (voided != true || !context.mounted) return;
    CustomSnackBar.showSuccess(context, message: context.l10n.collectionVoided);
  }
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

Future<void> _choose(BuildContext context, StatementLoaded state) async {
  final cubit = context.read<StatementCubit>();
  if (state.statement.remaining.isZero) {
    cubit.send(full: true);
    return;
  }
  final choice = await showStatementSendSheet(
    context,
    plates: state.statement.openPlates,
  );
  if (choice != null) cubit.send(full: choice.full, plate: choice.plate);
}

Future<void> _sendPdf(BuildContext context, StatementLoaded state) async {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final settings = context.read<SettingsCubit>().state.settings;
  final shopName = settings?.shopName ?? ar.appTitle;
  final title = statementPdfTitle(ar, full: state.full, plate: state.plate);
  await sendOnWhatsapp(
    context,
    pdf: buildStatementPdf(
      state.statement,
      state.invoices,
      ar,
      full: state.full,
      plate: state.plate,
      today: state.today,
      shop: settings,
    ),
    fileName:
        '${title.replaceAll('/', '-')} ${AppFormat.fileDate(state.today)}.pdf',
    text: state.statement.whatsappMessage(ar, shopName, plate: state.plate),
    phone: state.statement.customer.phone,
  );
  if (context.mounted) context.read<StatementCubit>().done();
}

class _OpenInvoices extends StatefulWidget {
  final Statement statement;
  final DateTime today;
  final ValueChanged<int> onOpen;

  const _OpenInvoices({
    required this.statement,
    required this.today,
    required this.onOpen,
  });

  @override
  State<_OpenInvoices> createState() => _OpenInvoicesState();
}

class _OpenInvoicesState extends State<_OpenInvoices> {
  String? _plate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final plates = widget.statement.openPlates;
    final plate = plates.contains(_plate) ? _plate : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s8,
      children: [
        SectionHeader(title: l10n.openInvoicesHeader),
        if (plates.length > 1)
          ChoiceChips(
            options: [
              (null, l10n.statementAllPlates),
              for (final plate in plates) (plate, plate),
            ],
            selected: plate,
            onSelected: (plate) => setState(() => _plate = plate),
          ),
        for (final invoice
            in plate == null
                ? widget.statement.open
                : widget.statement.openOn(plate))
          DeferredInvoiceCard(
            invoice: invoice,
            today: widget.today,
            onTap: () => widget.onOpen(invoice.id),
          ),
      ],
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final Payment payment;
  final String title;
  final VoidCallback? onVoid;

  const _PaymentRow({required this.payment, required this.title, this.onVoid});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tile = AppListTile(
      title: title,
      subtitle: payment.allocationsLine(l10n),
      badge: payment.isVoided
          ? CustomBadge(text: l10n.voidedBadge, tone: AppTone.danger)
          : null,
      meta: payment.isCollection || payment.isVoided
          ? null
          : Text(
              l10n.downPaymentNoVoidHint,
              style: TS.regular12.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
      onTap: onVoid,
    );
    return onVoid == null ? MergeSemantics(child: tile) : tile;
  }
}
