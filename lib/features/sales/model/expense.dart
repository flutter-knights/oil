import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class Expense extends Equatable {
  final int id;
  final DateTime spentAt;
  final Money amount;
  final String? title;

  const Expense({
    required this.id,
    required this.spentAt,
    required this.amount,
    this.title,
  });

  @override
  List<Object?> get props => [id, spentAt, amount, title];
}
