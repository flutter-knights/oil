import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class ExpenseDraft extends Equatable {
  final DateTime spentAt;
  final Money amount;
  final String? title;

  const ExpenseDraft({required this.spentAt, required this.amount, this.title});

  @override
  List<Object?> get props => [spentAt, amount, title];
}
