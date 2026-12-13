import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/money.dart';
import '../model/supplier_account.dart';

sealed class SuppliersState extends Equatable {
  const SuppliersState();

  @override
  List<Object?> get props => const [];
}

final class SuppliersLoading extends SuppliersState {
  const SuppliersLoading();
}

final class SuppliersLoaded extends SuppliersState {
  final List<SupplierAccount> accounts;

  const SuppliersLoaded({required this.accounts});

  Money get total =>
      accounts.fold(Money.zero, (sum, account) => sum + account.remaining);

  int get owing =>
      accounts.where((account) => account.remaining.piasters > 0).length;

  List<String> get names => [
    for (final account in accounts) account.supplier.name,
  ];

  @override
  List<Object?> get props => [accounts];
}

final class SuppliersError extends SuppliersState {
  final Failure failure;

  const SuppliersError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
