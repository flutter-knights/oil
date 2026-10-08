import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/choice_chips.dart';
import '../../../../core/widgets/custom_numeric_input.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/expense.dart';
import '../../view_model/expense_cubit.dart';
import '../../view_model/expense_state.dart';

enum ExpenseOutcome { saved, deleted }

Future<ExpenseOutcome?> showExpenseSheet(
  BuildContext context, {
  required DateTime day,
  Expense? expense,
}) {
  return showAppBottomSheet<ExpenseOutcome>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<ExpenseCubit>()..start(day, expense),
      child: const _ExpenseSheet(),
    ),
  );
}

class _ExpenseSheet extends StatefulWidget {
  const _ExpenseSheet();

  @override
  State<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<_ExpenseSheet> {
  late final TextEditingController _amount;
  late final TextEditingController _title;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ExpenseCubit>();
    _amount = TextEditingController(
      text: DigitsInputFormatter.grouped(cubit.state.amount),
    )..addListener(() => cubit.amountChanged(_amount.text));
    _title = TextEditingController(text: cubit.state.title)
      ..addListener(() => cubit.titleChanged(_title.text));
  }

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final cubit = context.read<ExpenseCubit>();
    return BlocListener<ExpenseCubit, ExpenseState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case ExpenseStatus.saved:
            Navigator.of(context).pop(ExpenseOutcome.saved);
          case ExpenseStatus.deleted:
            Navigator.of(context).pop(ExpenseOutcome.deleted);
          case ExpenseStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case ExpenseStatus.editing || ExpenseStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<ExpenseCubit, ExpenseState>(
        buildWhen: (previous, current) =>
            previous.day != current.day ||
            previous.expense != current.expense ||
            previous.title != current.title ||
            previous.titles != current.titles ||
            previous.errors != current.errors ||
            previous.isBusy != current.isBusy,
        builder: (context, state) {
          final editing = state.isEditing;
          return AppBottomSheet(
            title: editing ? l10n.editExpense : l10n.newExpense,
            subtitle: l10n.expenseSheetDay(
              AppFormat.date(state.day, context.locale),
            ),
            footer: FormFooter(
              decorated: false,
              onPrimary: cubit.submit,
              primaryLabel: editing ? l10n.saveEdit : l10n.saveExpense,
              onSecondary: editing ? cubit.delete : null,
              secondaryLabel: editing ? l10n.delete : null,
              isLoading: state.isBusy,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                CustomNumericInput(
                  label: l10n.expenseAmount,
                  controller: _amount,
                  isRequired: true,
                  allowDecimal: false,
                  emphasized: true,
                  suffix: l10n.currencySymbol,
                  errorText: state.errors[ExpenseField.amount]?.localized(l10n),
                ),
                CustomTextInput(
                  label: l10n.expenseTitle,
                  controller: _title,
                  isOptional: true,
                ),
                if (state.titles.isNotEmpty)
                  ChoiceChips(
                    label: l10n.expenseUsedBefore,
                    options: [for (final title in state.titles) (title, title)],
                    selected: state.title.trim(),
                    onSelected: (title) => _title.text = title,
                  ),
                Text(
                  l10n.expenseUntitledHint,
                  style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
