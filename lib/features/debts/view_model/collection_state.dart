import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../model/allocation.dart';
import '../model/debt_invoice.dart';
import '../model/statement.dart';

enum CollectionStatus { editing, inProgress, saved, failed }

final class CollectionState extends Equatable {
  final Statement statement;
  final String amount;
  final int? saleId;
  final FieldError? error;
  final CollectionStatus status;
  final Failure? failure;
  final List<int> closed;

  const CollectionState({
    required this.statement,
    this.amount = '',
    this.saleId,
    this.error,
    this.status = CollectionStatus.editing,
    this.failure,
    this.closed = const [],
  });

  DebtInvoice? get target {
    final id = saleId;
    if (id == null) return null;
    for (final invoice in statement.open) {
      if (invoice.id == id) return invoice;
    }
    return null;
  }

  Money get ceiling => target?.remaining ?? statement.remaining;

  Money? get typed {
    final pounds = DigitsInputFormatter.wholeNumber(amount);
    return pounds == null ? null : Money.pounds(pounds);
  }

  Money? get value {
    final money = typed;
    if (money == null || money.piasters <= 0) return null;
    return money.compareTo(ceiling) > 0 ? null : money;
  }

  List<Allocation> get allocations {
    final money = value;
    if (money == null) return const [];
    final invoice = target;
    if (invoice != null) {
      return [Allocation(saleId: invoice.id, amount: money)];
    }
    return allocate(money, statement.open);
  }

  Money get after => statement.remaining - (value ?? Money.zero);

  bool get isBusy => switch (status) {
    CollectionStatus.inProgress || CollectionStatus.saved => true,
    CollectionStatus.editing || CollectionStatus.failed => false,
  };

  CollectionState copyWith({
    String? amount,
    int? Function()? saleId,
    FieldError? Function()? error,
    CollectionStatus? status,
    Failure? Function()? failure,
    List<int>? closed,
  }) {
    return CollectionState(
      statement: statement,
      amount: amount ?? this.amount,
      saleId: saleId == null ? this.saleId : saleId(),
      error: error == null ? this.error : error(),
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
      closed: closed ?? this.closed,
    );
  }

  @override
  List<Object?> get props => [
    statement,
    amount,
    saleId,
    error,
    status,
    failure,
    closed,
  ];
}
