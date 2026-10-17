import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/presentation/utils/url_launching.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/whatsapp.dart';
import '../../../core/widgets/app_scaffold.dart';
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

class InvoiceView extends StatefulWidget {
  final int id;

  const InvoiceView({super.key, required this.id});

  @override
  State<InvoiceView> createState() => _InvoiceViewState();
}

class _InvoiceViewState extends State<InvoiceView> {
  Future<Uint8List>? _pdf;

  Future<Uint8List> _layout(PdfPageFormat _) => _pdf!;

  void _print() => _attempt(
    () => Printing.layoutPdf(
      onLayout: _layout,
      name: context.l10n.invoiceTitle(widget.id),
      format: PdfPageFormat.a5,
    ),
  );

  void _share() => _attempt(
    () async => Printing.sharePdf(
      bytes: await _pdf!,
      filename: 'invoice-${widget.id}.pdf',
    ),
  );

  Future<void> _attempt(Future<bool> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      CustomSnackBar.showError(context, message: context.l10n.genericError);
    }
  }

  Future<void> _sendWhatsapp(String number, Invoice invoice) {
    final ar = lookupAppLocalizations(const Locale('ar'));
    final shopName =
        context.read<SettingsCubit>().state.settings?.shopName ?? ar.appTitle;
    return launchExternalUri(
      context,
      whatsappUri(number, invoice.whatsappMessage(ar, shopName)),
    );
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
        final number = state is InvoiceLoaded
            ? whatsappNumber(state.invoice.customerPhone)
            : null;
        return AppScaffold(
          title: l10n.invoiceTitle(widget.id),
          subtitle: l10n.invoicePreview,
          actions: [
            if (state is InvoiceLoaded && number != null)
              CustomIconButton(
                icon: AppIcons.message,
                tooltip: l10n.whatsapp,
                onTap: () => _sendWhatsapp(number, state.invoice),
              ),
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
            InvoiceLoaded(:final invoice) => Semantics(
              container: true,
              label:
                  '${l10n.invoiceTitle(widget.id)} · '
                  '${AppFormat.isolate(invoice.customerName)} · '
                  '${l10n.moneySemantics(AppFormat.money(invoice.total))}',
              child: PdfPreview(
                build: _layout,
                useActions: false,
                initialPageFormat: PdfPageFormat.a5,
                scrollViewDecoration: BoxDecoration(
                  color: context.colorScheme.surface,
                ),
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
            ),
          },
          bottomBar: state is InvoiceLoaded
              ? FormFooter(
                  onPrimary: _print,
                  primaryLabel: l10n.invoicePrint,
                  primaryIcon: AppIcons.print,
                  onSecondary: _share,
                  secondaryLabel: l10n.invoiceShare,
                  secondaryIcon: AppIcons.share,
                )
              : null,
        );
      },
    );
  }
}
