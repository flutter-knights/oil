import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/choice_chips.dart';
import '../../../../core/widgets/custom_numeric_input.dart';
import '../../../../core/widgets/custom_segmented_control.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../model/statement.dart';
import '../../view_model/collection_cubit.dart';
import '../../view_model/collection_state.dart';
import 'debt_text.dart';
import 'payment_allocation_preview.dart';

typedef CollectionOutcome = ({Money amount, List<int> closed});

const _presets = [Money.pounds(500), Money.pounds(1000)];

Future<CollectionOutcome?> showCollectionSheet(
  BuildContext context, {
  required Statement statement,
  required DateTime today,
}) {
  return showAppBottomSheet<CollectionOutcome>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<CollectionCubit>()..start(statement),
      child: _CollectionSheet(today: today),
    ),
  );
}

class _CollectionSheet extends StatefulWidget {
  final DateTime today;

  const _CollectionSheet({required this.today});

  @override
  State<_CollectionSheet> createState() => _CollectionSheetState();
}

class _CollectionSheetState extends State<_CollectionSheet> {
  late final TextEditingController _amount;
  bool _choosing = false;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<CollectionCubit>();
    _amount = TextEditingController()
      ..addListener(() => cubit.amountChanged(_amount.text));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<CollectionCubit>();
    return BlocListener<CollectionCubit, CollectionState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case CollectionStatus.saved:
            Navigator.of(
              context,
            ).pop((amount: state.value!, closed: state.closed));
          case CollectionStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case CollectionStatus.editing || CollectionStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<CollectionCubit, CollectionState>(
        buildWhen: (previous, current) =>
            previous.statement != current.statement ||
            previous.typed != current.typed ||
            previous.saleId != current.saleId ||
            previous.error != current.error ||
            previous.isBusy != current.isBusy,
        builder: (context, state) {
          final statement = state.statement;
          final ceiling = state.ceiling;
          final canPick = statement.open.length > 1;
          final needsPick = _choosing && state.saleId == null;
          return AppBottomSheet(
            title: l10n.recordPayment,
            subtitle: statement.recordSubtitle(l10n),
            footer: FormFooter(
              decorated: false,
              onPrimary: needsPick ? null : cubit.submit,
              primaryLabel: l10n.confirmPayment,
              isLoading: state.isBusy,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                if (canPick)
                  CustomSegmentedControl<bool>(
                    selected: _choosing,
                    enabled: !state.isBusy,
                    segments: [
                      (false, l10n.oldestFirstMode),
                      (true, l10n.chooseInvoiceMode),
                    ],
                    onSegmentChanged: (choosing) {
                      setState(() => _choosing = choosing);
                      if (!choosing) cubit.chooseInvoice(null);
                    },
                  ),
                if (_choosing)
                  ChoiceChips(
                    options: [
                      for (final invoice in statement.open)
                        (invoice.id, l10n.invoiceTitle(invoice.id)),
                    ],
                    selected: state.saleId,
                    onSelected: (id) {
                      if (state.isBusy) return;
                      cubit.chooseInvoice(id);
                    },
                  ),
                CustomNumericInput(
                  label: l10n.amount,
                  controller: _amount,
                  isRequired: true,
                  enabled: !state.isBusy && !needsPick,
                  allowDecimal: false,
                  suffix: l10n.currencySymbol,
                  helper: state.target == null
                      ? null
                      : l10n.onInvoice(state.target!.id),
                  errorText: state.error?.localized(l10n),
                ),
                if (!needsPick)
                  ChoiceChips(
                    options: [
                      (ceiling, l10n.payAll(AppFormat.money(ceiling))),
                      for (final preset in _presets)
                        if (preset.compareTo(ceiling) < 0)
                          (preset, AppFormat.money(preset)),
                    ],
                    selected: state.typed,
                    onSelected: (amount) {
                      if (state.isBusy) return;
                      _amount.text = DigitsInputFormatter.grouped(
                        '${amount.piasters ~/ 100}',
                      );
                    },
                  ),
                if (state.value != null && !needsPick) ...[
                  PaymentAllocationPreview(
                    open: statement.open,
                    allocations: state.allocations,
                    today: widget.today,
                    directed: state.saleId != null,
                  ),
                  SummaryRow(
                    label: l10n.owesAfterPayment,
                    amount: state.after,
                    tone: AppTone.danger,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
