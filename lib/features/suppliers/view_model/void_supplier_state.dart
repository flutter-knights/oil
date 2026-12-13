import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';

enum VoidSupplierStatus { confirm, inProgress, voided, failed }

final class VoidSupplierState extends Equatable {
  final VoidSupplierStatus status;
  final Failure? failure;

  const VoidSupplierState({
    this.status = VoidSupplierStatus.confirm,
    this.failure,
  });

  bool get isBusy =>
      status == VoidSupplierStatus.inProgress ||
      status == VoidSupplierStatus.voided;

  @override
  List<Object?> get props => [status, failure];
}
