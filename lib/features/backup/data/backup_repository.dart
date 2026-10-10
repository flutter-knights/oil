import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../model/backup_copy.dart';
import 'backup_local_data_source.dart';
import 'backup_remote_data_source.dart';

class BackupRepository {
  static const keptCopies = 3;

  final BackupLocalDataSource local;
  final BackupRemoteDataSource remote;

  const BackupRepository({required this.local, required this.remote});

  Stream<Either<Failure, Unit>> watchChanges() =>
      guardStream(() => local.watchChanges().map((_) => unit));

  Stream<Either<Failure, bool>> watchOnline() =>
      guardStream(remote.watchOnline);

  Future<Either<Failure, BackupCopy>> backUp({required bool interactive}) =>
      guard(() async {
        final file = await local.snapshot();
        try {
          final copy = await remote.upload(
            file,
            schemaVersion: local.schemaVersion,
            interactive: interactive,
          );
          await guard(() => remote.prune(keep: keptCopies));
          return copy;
        } finally {
          await local.discard(file);
        }
      });

  Future<Either<Failure, List<BackupCopy>>> copies() =>
      guard(() => remote.copies(interactive: true));

  Future<Either<Failure, BackupCopy?>> latest() =>
      guard(() async => (await remote.copies(interactive: false)).firstOrNull);

  Future<Either<Failure, Unit>> restore(BackupCopy copy) => guard(() async {
    final file = await local.scratchFile();
    try {
      await remote.download(copy, file);
      await local.restore(file);
      return unit;
    } finally {
      await local.discard(file);
    }
  });
}
