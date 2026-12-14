import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/supplier_account.dart';

sealed class SupplierState extends Equatable {
  const SupplierState();

  @override
  List<Object?> get props => const [];
}

final class SupplierLoading extends SupplierState {
  const SupplierLoading();
}

final class SupplierLoaded extends SupplierState {
  final SupplierAccount account;
  final DateTime today;

  const SupplierLoaded({required this.account, required this.today});

  @override
  List<Object?> get props => [account, today];
}

final class SupplierError extends SupplierState {
  final Failure failure;

  const SupplierError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
