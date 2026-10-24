import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../model/allocation.dart';
import '../model/statement.dart';

enum CollectionStatus { editing, inProgress, saved, failed }

final class CollectionState extends Equatable {
  final Statement statement;
  final String amount;
  final bool choosing;
  final int? saleId;
  final FieldError? error;
  final CollectionStatus status;
  final Failure? failure;
  final List<int> closed;

  const CollectionState({
    required this.statement,
    this.amount = '',
    this.choosing = false,
    this.saleId,
    this.error,
    this.status = CollectionStatus.editing,
    this.failure,
    this.closed = const [],
  });

  bool get needsPick => choosing && saleId == null;

  Money get ceiling =>
      statement.open
          .where((invoice) => invoice.id == saleId)
          .firstOrNull
          ?.remaining ??
      statement.remaining;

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
    final id = saleId;
    if (id == null) return allocate(money, statement.open);
    return allocateTo(money, id, statement.open) ?? const [];
  }

  Money get after => statement.remaining - (value ?? Money.zero);

  bool get isBusy => switch (status) {
    CollectionStatus.inProgress || CollectionStatus.saved => true,
    CollectionStatus.editing || CollectionStatus.failed => false,
  };

  CollectionState copyWith({
    String? amount,
    bool? choosing,
    int? Function()? saleId,
    FieldError? Function()? error,
    CollectionStatus? status,
    Failure? Function()? failure,
    List<int>? closed,
  }) {
    return CollectionState(
      statement: statement,
      amount: amount ?? this.amount,
      choosing: choosing ?? this.choosing,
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
    choosing,
    saleId,
    error,
    status,
    failure,
    closed,
  ];
}
