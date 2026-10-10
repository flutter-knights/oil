import 'package:equatable/equatable.dart';

class BackupCopy extends Equatable {
  final String id;
  final DateTime createdAt;
  final int size;

  const BackupCopy({
    required this.id,
    required this.createdAt,
    required this.size,
  });

  @override
  List<Object?> get props => [id, createdAt, size];
}
