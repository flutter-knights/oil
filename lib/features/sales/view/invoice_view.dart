import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/presentation/utils/whatsapp_sending.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/callout_panel.dart';
import '../../../core/widgets/custom_badge.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_icon_button.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../products/model/oil_change.dart';
import '../../settings/view_model/settings_cubit.dart';
import '../model/invoice.dart';
import '../model/reminder.dart';
import '../view_model/invoice_cubit.dart';
import '../view_model/invoice_state.dart';
import 'invoice/invoice_pdf.dart';
import 'widgets/invoice_send_sheet.dart';
import 'widgets/reminder_sheet.dart';
import 'widgets/reminder_text.dart';
import 'widgets/sale_text.dart';
import 'widgets/void_sale_sheet.dart';

class InvoiceView extends StatefulWidget {
  final int id;

  const InvoiceView({super.key, required this.id});

  @override
  State<InvoiceView> createState() => _InvoiceViewState();
}

class _InvoiceViewState extends State<InvoiceView> {
  Future<Uint8List>? _pdf;
  bool _sending = false;

  Future<Uint8List> _layout(PdfPageFormat _) => _pdf!;

  String _fileName(Invoice invoice) {
    final title = lookupAppLocalizations(
      const Locale('ar'),
    ).invoiceTitle(widget.id);
    return '$title - ${AppFormat.fileDate(invoice.createdAt)}.pdf';
  }

  void _share(Invoice invoice) => _attempt(
    () async =>
        Printing.sharePdf(bytes: await _pdf!, filename: _fileName(invoice)),
  );

  Future<void> _attempt(Future<bool> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      CustomSnackBar.showError(context, message: context.l10n.genericError);
    }
  }

  Future<void> _void(Invoice invoice) async {
    final voided = await showVoidSaleSheet(
      context,
      saleId: widget.id,
      customerName: invoice.customerName,
    );
    if (!mounted || voided != true) return;
    CustomSnackBar.showSuccess(context, message: context.l10n.saleVoided);
    context.pop();
  }

  Future<void> _remind(ReminderTarget target) async {
    final saved = await showReminderSheet(context, target);
    if (!mounted || !saved) return;
    context.read<InvoiceCubit>().refresh(widget.id);
  }

  Widget _loadedBody(BuildContext context, Invoice invoice) {
    final l10n = context.l10n;
    final preview = Semantics(
      container: true,
      label:
          '${l10n.invoiceTitle(widget.id)} · '
          '${AppFormat.isolate(invoice.customerName)} · '
          '${l10n.moneySemantics(AppFormat.money(invoice.total))}',
      child: PdfPreview(
        build: _layout,
        useActions: false,
        initialPageFormat: PdfPageFormat.a5,
        scrollViewDecoration: BoxDecoration(color: context.colorScheme.surface),
        onError: (context, _) => ScrollableCenter(
          child: CustomErrorView(
            message: context.l10n.genericError,
            onRetry: () {
              _pdf = null;
              context.read<InvoiceCubit>().load(widget.id);
            },
          ),
        ),
      ),
    );
    final targets = invoice.reminderTargets;
    return Column(
      children: [
        if (invoice.isVoided)
          Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            child: CalloutPanel(
              tone: AppTone.danger,
              title: l10n.voidedBadge,
              icon: AppIcons.delete,
            ),
          ),
        Expanded(child: preview),
        if (targets.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            child: Column(
              spacing: AppSpacing.s8,
              children: [
                for (final target in targets)
                  _ReminderRow(
                    kind: target.kind,
                    remindOn: target.remindOn,
                    soldOn: invoice.createdAt,
                    sent: invoice.reminders[target.kind]?.sentAt != null,
                    onPressed: () => _remind(target),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _send(Invoice invoice) async {
    final withBalance = invoice.owesOnOthers
        ? await showInvoiceSendSheet(context, owed: invoice.owed)
        : false;
    if (withBalance == null || !mounted) return;
    setState(() => _sending = true);
    final ar = lookupAppLocalizations(const Locale('ar'));
    final shop = context.read<SettingsCubit>().state.settings;
    final shopName = shop?.shopName ?? ar.appTitle;
    await sendOnWhatsapp(
      context,
      pdf: withBalance
          ? buildInvoicePdf(invoice, ar, shop: shop, withBalance: true)
          : _pdf!,
      fileName: _fileName(invoice),
      text: invoice.whatsappMessage(ar, shopName, today: DateTime.now()),
      phone: invoice.customerPhone,
    );
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<InvoiceCubit, InvoiceState>(
      builder: (context, state) {
        if (state is InvoiceLoaded) {
          _pdf ??= buildInvoicePdf(
            state.invoice,
            lookupAppLocalizations(const Locale('ar')),
            shop: context.read<SettingsCubit>().state.settings,
          )..ignore();
        }
        final live = state is InvoiceLoaded && !state.invoice.isVoided
            ? state.invoice
            : null;
        return AppScaffold(
          title: l10n.invoiceTitle(widget.id),
          subtitle: l10n.invoicePreview,
          actions: [
            if (live != null) ...[
              CustomIconButton(
                icon: AppIcons.share,
                tooltip: l10n.invoiceShare,
                style: CustomIconButtonStyle.soft,
                onTap: _sending ? null : () => _share(live),
              ),
              CustomIconButton(
                icon: AppIcons.delete,
                tooltip: l10n.voidSaleTitle,
                style: CustomIconButtonStyle.soft,
                tone: AppTone.danger,
                onTap: () => _void(live),
              ),
            ],
          ],
          body: switch (state) {
            InvoiceLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            InvoiceError(:final failure) => ScrollableCenter(
              child: CustomErrorView(
                message: failure.localized(l10n),
                onRetry: () => context.read<InvoiceCubit>().load(widget.id),
              ),
            ),
            InvoiceLoaded(:final invoice) => _loadedBody(context, invoice),
          },
          bottomBar: live != null
              ? FormFooter(
                  onPrimary: () => _send(live),
                  primaryLabel: l10n.whatsapp,
                  primaryIcon: AppIcons.whatsapp,
                  primaryTone: AppTone.success,
                  isLoading: _sending,
                  onSecondary: () => context.pop(),
                  secondaryLabel: l10n.invoiceDone,
                  secondaryIcon: AppIcons.success,
                )
              : null,
        );
      },
    );
  }
}

class _ReminderRow extends StatelessWidget {
  final OilKind kind;
  final DateTime? remindOn;
  final DateTime soldOn;
  final bool sent;
  final VoidCallback onPressed;

  const _ReminderRow({
    required this.kind,
    required this.remindOn,
    required this.soldOn,
    required this.sent,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final due = remindOn;
    return SectionCard(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s14,
      ),
      child: AppListTile(
        title: kind.nextTitle(l10n),
        subtitle: due == null
            ? l10n.reminderNone
            : l10n.reminderDueDay(
                AppFormat.dayMonthFrom(due, context.locale, from: soldOn),
              ),
        meta: sent
            ? CustomBadge(text: l10n.reminderSent, tone: AppTone.neutral)
            : null,
        trailing: CustomElevatedButton(
          variant: ButtonVariant.text,
          size: ButtonSize.compact,
          onPressed: onPressed,
          child: Text(due == null ? l10n.reminderAdd : l10n.reminderEdit),
        ),
      ),
    );
  }
}
