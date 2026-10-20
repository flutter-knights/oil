import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';

enum VoidCollectionStatus { confirm, inProgress, voided, failed }

final class VoidCollectionState extends Equatable {
  final VoidCollectionStatus status;
  final Failure? failure;

  const VoidCollectionState({
    this.status = VoidCollectionStatus.confirm,
    this.failure,
  });

  bool get isBusy =>
      status == VoidCollectionStatus.inProgress ||
      status == VoidCollectionStatus.voided;

  @override
  List<Object?> get props => [status, failure];
}
