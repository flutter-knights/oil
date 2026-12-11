import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../products/model/oil_change.dart';
import '../../products/model/product.dart';
import '../model/customer.dart';
import '../model/reminder.dart';
import '../model/sale_line.dart';
import '../model/stock.dart';

enum SaleField { customerName, phone, plate, paidNow, lines }

enum NewSaleStatus {
  loading,
  loadFailed,
  editing,
  confirmShortage,
  inProgress,
  saved,
  failed,
}

final class NewSaleState extends Equatable {
  final List<Customer> customers;
  final List<Product> products;
  final Map<SaleField, String> input;
  final bool isDebt;
  final List<SaleLine> lines;
  final Map<SaleField, FieldError> errors;
  final SaleLine? pending;
  final int? pendingIndex;
  final bool phoneFromMatch;
  final NewSaleStatus status;
  final Failure? failure;
  final int? savedId;
  final DateTime? day;
  final DateTime? today;
  final bool reminderOn;
  final ReminderSpan? reminderSpan;
  final DateTime? reminderDay;

  const NewSaleState({
    this.customers = const [],
    this.products = const [],
    this.input = const {},
    this.isDebt = false,
    this.lines = const [],
    this.errors = const {},
    this.pending,
    this.pendingIndex,
    this.phoneFromMatch = false,
    this.status = NewSaleStatus.loading,
    this.failure,
    this.savedId,
    this.day,
    this.today,
    this.reminderOn = false,
    this.reminderSpan,
    this.reminderDay,
  });

  String text(SaleField field) => (input[field] ?? '').trim();

  Customer? get match => customers.named(text(SaleField.customerName));

  Money get total => lines.fold(Money.zero, (sum, line) => sum + line.total);

  Money get listTotal =>
      lines.fold(Money.zero, (sum, line) => sum + line.listTotal);

  Money get saving => listTotal - total;

  OilVisit? get oilVisit => visitOf([for (final line in lines) line.oilLine]);

  DateTime? get saleDay => switch (day ?? today) {
    final value? => DateTime(value.year, value.month, value.day),
    null => null,
  };

  ReminderSpan? get activeSpan {
    final visit = oilVisit;
    if (visit == null || reminderDay != null) return null;
    return reminderSpan ?? ReminderSpan.forMonths(intervalMonths(visit.grade));
  }

  DateTime? get remindOn {
    final from = saleDay;
    if (!reminderOn || oilVisit == null || from == null) return null;
    return reminderDay ?? activeSpan?.dueFrom(from);
  }

  bool get asksReminderPhone =>
      !isDebt && remindOn != null && (match?.phone ?? '').trim().isEmpty;

  Money get paidNow => Money.pounds(
    DigitsInputFormatter.wholeNumber(text(SaleField.paidNow)) ?? 0,
  );

  Money get remaining => total - paidNow;

  Shortage? shortageAt(int index) =>
      shortageFor(lines[index], lines.take(index));

  Shortage? get pendingShortage {
    final line = pending;
    if (line == null) return null;
    return shortageFor(line, lines.take(pendingIndex ?? lines.length));
  }

  bool get isBusy => switch (status) {
    NewSaleStatus.inProgress || NewSaleStatus.saved => true,
    NewSaleStatus.loading ||
    NewSaleStatus.loadFailed ||
    NewSaleStatus.editing ||
    NewSaleStatus.confirmShortage ||
    NewSaleStatus.failed => false,
  };

  NewSaleState copyWith({
    List<Customer>? customers,
    List<Product>? products,
    Map<SaleField, String>? input,
    bool? isDebt,
    List<SaleLine>? lines,
    Map<SaleField, FieldError>? errors,
    SaleLine? Function()? pending,
    int? Function()? pendingIndex,
    bool? phoneFromMatch,
    NewSaleStatus? status,
    Failure? Function()? failure,
    int? savedId,
    DateTime? day,
    DateTime? today,
    bool? reminderOn,
    ReminderSpan? reminderSpan,
    DateTime? Function()? reminderDay,
  }) {
    return NewSaleState(
      customers: customers ?? this.customers,
      products: products ?? this.products,
      input: input ?? this.input,
      isDebt: isDebt ?? this.isDebt,
      lines: lines ?? this.lines,
      errors: errors ?? this.errors,
      pending: pending == null ? this.pending : pending(),
      pendingIndex: pendingIndex == null ? this.pendingIndex : pendingIndex(),
      phoneFromMatch: phoneFromMatch ?? this.phoneFromMatch,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
      savedId: savedId ?? this.savedId,
      day: day ?? this.day,
      today: today ?? this.today,
      reminderOn: reminderOn ?? this.reminderOn,
      reminderSpan: reminderSpan ?? this.reminderSpan,
      reminderDay: reminderDay == null ? this.reminderDay : reminderDay(),
    );
  }

  @override
  List<Object?> get props => [
    customers,
    products,
    input,
    isDebt,
    lines,
    errors,
    pending,
    pendingIndex,
    phoneFromMatch,
    status,
    failure,
    savedId,
    day,
    today,
    reminderOn,
    reminderSpan,
    reminderDay,
  ];
}
