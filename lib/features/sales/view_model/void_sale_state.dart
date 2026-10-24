import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/void_preview.dart';

enum VoidSaleStatus { idle, inProgress, voided, failed }

final class VoidSaleState extends Equatable {
  final VoidSaleStatus status;
  final VoidPreview? preview;
  final Failure? failure;

  const VoidSaleState({
    this.status = VoidSaleStatus.idle,
    this.preview,
    this.failure,
  });

  bool get isBusy =>
      status == VoidSaleStatus.inProgress || status == VoidSaleStatus.voided;

  VoidSaleState copyWith({
    VoidSaleStatus? status,
    Failure? Function()? failure,
  }) {
    return VoidSaleState(
      status: status ?? this.status,
      preview: preview,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [status, preview, failure];
}
