import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/export_data.dart';
import '../model/export_kind.dart';

enum ExportStatus { idle, inProgress, ready, failed }

final class ExportState extends Equatable {
  final ExportStatus status;
  final ExportKind? kind;
  final ExportData? data;
  final Failure? failure;

  const ExportState({
    this.status = ExportStatus.idle,
    this.kind,
    this.data,
    this.failure,
  });

  bool get isBusy =>
      status == ExportStatus.inProgress || status == ExportStatus.ready;

  @override
  List<Object?> get props => [status, kind, data, failure];
}
