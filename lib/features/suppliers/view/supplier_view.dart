import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/presentation/utils/url_launching.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_badge.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_icon_button.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/section_header.dart';
import '../view_model/supplier_cubit.dart';
import '../view_model/supplier_state.dart';
import 'widgets/supplier_invoice_sheet.dart';
import 'widgets/supplier_payment_sheet.dart';
import 'widgets/supplier_tiles.dart';
import 'widgets/void_supplier_invoice_sheet.dart';
import 'widgets/void_supplier_payment_sheet.dart';

class SupplierView extends StatelessWidget {
  final int id;

  const SupplierView({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<SupplierCubit, SupplierState>(
      builder: (context, state) {
        final supplier = state is SupplierLoaded
            ? state.account.supplier
            : null;
        final phone = supplier?.phone;
        return AppScaffold(
          title: supplier?.name ?? l10n.suppliersTitle,
          subtitle: phone == null ? null : AppFormat.isolate(phone),
          actions: [
            if (phone != null)
              CustomIconButton(
                icon: AppIcons.phone,
                tooltip: l10n.callSupplier,
                onTap: () =>
                    launchExternalUri(context, Uri(scheme: 'tel', path: phone)),
              ),
          ],
          body: switch (state) {
            SupplierLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            SupplierError(:final failure) => ScrollableCenter(
              child: CustomErrorView(
                message: failure.localized(l10n),
                onRetry: () => context.read<SupplierCubit>().watch(id),
              ),
            ),
            SupplierLoaded() => _SupplierBody(state: state),
          },
        );
      },
    );
  }
}

class _SupplierBody extends StatelessWidget {
  final SupplierLoaded state;

  const _SupplierBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final grey = TS.regular12.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    final SupplierLoaded(:account, :today) = state;
    final owed = account.remaining.piasters > 0;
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.s4,
                  children: [
                    Text(l10n.supplierRemaining, style: grey),
                    if (owed)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: MoneyText(
                          account.remaining,
                          size: MoneySize.lg,
                          tone: AppTone.danger,
                        ),
                      )
                    else
                      CustomBadge(
                        text: l10n.supplierSettled,
                        tone: AppTone.success,
                      ),
                    Text(
                      l10n.supplierOpenCount(account.open.length),
                      style: grey,
                    ),
                  ],
                ),
                Row(
                  spacing: AppSpacing.s8,
                  children: [
                    if (owed)
                      Expanded(
                        child: CustomElevatedButton(
                          onPressed: () => showSupplierPaymentSheet(
                            context,
                            account: account,
                            today: today,
                          ),
                          child: Text(l10n.supplierPay),
                        ),
                      ),
                    Expanded(
                      child: CustomElevatedButton(
                        variant: ButtonVariant.tonal,
                        onPressed: () =>
                            showSupplierInvoiceSheet(context, account: account),
                        child: Text(l10n.supplierNewInvoice),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (account.open.isNotEmpty)
            _section(
              SectionHeader(
                title: l10n.openInvoicesHeader,
                badge: CustomBadge(
                  text: '${account.open.length}',
                  tone: AppTone.neutral,
                ),
              ),
              [
                DividedList(
                  children: [
                    for (final invoice in account.open)
                      SupplierInvoiceTile(
                        invoice: invoice,
                        today: today,
                        onTap: () => showVoidSupplierInvoiceSheet(
                          context,
                          account: account,
                          invoice: invoice,
                          today: today,
                        ),
                      ),
                  ],
                ),
                Text(l10n.supplierOldestFirst, style: grey),
              ],
            ),
          if (account.paidOff.isNotEmpty)
            _section(SectionHeader(title: l10n.paidOffHeader), [
              DividedList(
                children: [
                  for (final invoice in account.paidOff)
                    SupplierInvoiceTile(
                      invoice: invoice,
                      today: today,
                      onTap: () => showVoidSupplierInvoiceSheet(
                        context,
                        account: account,
                        invoice: invoice,
                        today: today,
                      ),
                    ),
                ],
              ),
            ]),
          if (account.payments.isNotEmpty)
            _section(SectionHeader(title: l10n.paymentsHeader), [
              DividedList(
                children: [
                  for (final payment in account.payments)
                    SupplierPaymentTile(
                      payment: payment,
                      today: today,
                      onTap: () => showVoidSupplierPaymentSheet(
                        context,
                        account: account,
                        payment: payment,
                        today: today,
                      ),
                    ),
                ],
              ),
              Text(l10n.supplierWithInvoiceNote, style: grey),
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
}
