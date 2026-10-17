import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class DayProfit extends Equatable {
  final DateTime day;
  final Money salesProfit;
  final Money expenses;

  const DayProfit({
    required this.day,
    required this.salesProfit,
    required this.expenses,
  });

  Money get net => salesProfit - expenses;

  @override
  List<Object?> get props => [day, salesProfit, expenses];
}
