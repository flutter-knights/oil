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
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/callout_panel.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_icon_button.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../settings/view_model/settings_cubit.dart';
import '../model/invoice.dart';
import '../view_model/invoice_cubit.dart';
import '../view_model/invoice_state.dart';
import 'invoice/invoice_pdf.dart';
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

  Widget _loadedBody(
    BuildContext context,
    Invoice invoice,
    DateTime? nextChange,
  ) {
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
    if (invoice.isVoided) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            child: CalloutPanel(
              tone: AppTone.danger,
              title: l10n.voidedBadge,
              icon: AppIcons.delete,
            ),
          ),
          Expanded(child: preview),
        ],
      );
    }
    if (nextChange == null) return preview;
    return Column(
      children: [
        Expanded(child: preview),
        Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
          child: CalloutPanel(
            tone: AppTone.info,
            title: l10n.invoiceNextChange(
              AppFormat.dayMonth(nextChange, context.locale),
            ),
            icon: AppIcons.droplet,
            body: l10n.invoiceNextChangeNote(AppFormat.month(nextChange, 'ar')),
          ),
        ),
      ],
    );
  }

  Future<void> _send(Invoice invoice, DateTime? nextChange) async {
    setState(() => _sending = true);
    final ar = lookupAppLocalizations(const Locale('ar'));
    final shopName =
        context.read<SettingsCubit>().state.settings?.shopName ?? ar.appTitle;
    await sendOnWhatsapp(
      context,
      pdf: _pdf!,
      fileName: _fileName(invoice),
      text: invoice.whatsappMessage(ar, shopName, nextChange: nextChange),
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
        final nextChange = state is InvoiceLoaded ? state.nextChange : null;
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
            InvoiceLoaded(:final invoice, :final nextChange) => _loadedBody(
              context,
              invoice,
              nextChange,
            ),
          },
          bottomBar: live != null
              ? FormFooter(
                  onPrimary: () => _send(live, nextChange),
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
