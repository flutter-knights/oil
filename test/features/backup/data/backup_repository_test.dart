import 'dart:async';
import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/backup/data/backup_repository.dart';
import 'package:oil/features/backup/model/backup_copy.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/backup.dart';

final _snapshot = File('oil_snapshot_1.sqlite');
final _scratch = File('oil_restore_1.sqlite');
final _copy = sampleCopy();

final _sqlite = SqliteException(
  extendedResultCode: 13,
  message: 'database or disk is full',
);

Matcher _failed<T>(Matcher matcher) => isA<Left<Failure, T>>().having(
  (left) => left.fold((failure) => failure, (_) => null),
  'failure',
  matcher,
);

void main() {
  late MockBackupLocalDataSource local;
  late MockBackupRemoteDataSource remote;
  late BackupRepository repository;

  setUpAll(() {
    registerFallbackValue(File(''));
    registerFallbackValue(sampleCopy());
  });

  setUp(() {
    local = MockBackupLocalDataSource();
    remote = MockBackupRemoteDataSource();
    repository = BackupRepository(local: local, remote: remote);
    when(() => local.schemaVersion).thenReturn(1);
    when(() => local.snapshot()).thenAnswer((_) async => _snapshot);
    when(() => local.scratchFile()).thenAnswer((_) async => _scratch);
    when(() => local.discard(any())).thenAnswer((_) async {});
    when(() => remote.prune(keep: any(named: 'keep'))).thenAnswer((_) async {});
  });

  test('keeps three copies', () {
    expect(BackupRepository.keptCopies, 3);
  });

  test('watchChanges passes each change as unit and errors as Lefts', () {
    final changes = StreamController<void>();
    when(() => local.watchChanges()).thenAnswer((_) => changes.stream);
    final guarded = repository.watchChanges();
    changes
      ..add(null)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        const Right<Failure, Unit>(unit),
        _failed<Unit>(isA<DatabaseFailure>()),
        emitsDone,
      ]),
    );
  });

  test('watchOnline passes the network state and errors as Lefts', () {
    final online = StreamController<bool>();
    when(() => remote.watchOnline()).thenAnswer((_) => online.stream);
    final guarded = repository.watchOnline();
    online
      ..add(false)
      ..add(true)
      ..addError(const SocketException('Network is unreachable'))
      ..close();

    expect(
      guarded,
      emitsInOrder([
        const Right<Failure, bool>(false),
        const Right<Failure, bool>(true),
        _failed<bool>(isA<NetworkFailure>()),
        emitsDone,
      ]),
    );
  });

  test(
    'backUp uploads a snapshot, prunes to three and deletes the snapshot',
    () async {
      when(
        () => remote.upload(_snapshot, schemaVersion: 1, interactive: true),
      ).thenAnswer((_) async => _copy);

      expect(
        await repository.backUp(interactive: true),
        Right<Failure, BackupCopy>(_copy),
      );
      verifyInOrder([
        () => local.snapshot(),
        () => remote.upload(_snapshot, schemaVersion: 1, interactive: true),
        () => remote.prune(keep: 3),
        () => local.discard(_snapshot),
      ]);
    },
  );

  test('a failed upload never prunes and still deletes the snapshot', () async {
    when(
      () => remote.upload(_snapshot, schemaVersion: 1, interactive: false),
    ).thenThrow(const NetworkFailure('No internet connection.'));

    expect(
      await repository.backUp(interactive: false),
      _failed<BackupCopy>(isA<NetworkFailure>()),
    );
    verifyNever(() => remote.prune(keep: any(named: 'keep')));
    verify(() => local.discard(_snapshot)).called(1);
  });

  test('a failed prune still backs up', () async {
    when(
      () => remote.upload(_snapshot, schemaVersion: 1, interactive: false),
    ).thenAnswer((_) async => _copy);
    when(
      () => remote.prune(keep: 3),
    ).thenThrow(const TimeoutFailure('Drive timed out.'));

    expect(
      await repository.backUp(interactive: false),
      Right<Failure, BackupCopy>(_copy),
    );
    verify(() => local.discard(_snapshot)).called(1);
  });

  test('a failed snapshot uploads nothing', () async {
    when(() => local.snapshot()).thenThrow(_sqlite);

    expect(
      await repository.backUp(interactive: true),
      _failed<BackupCopy>(isA<DatabaseFailure>()),
    );
    verifyNever(
      () => remote.upload(
        any(),
        schemaVersion: any(named: 'schemaVersion'),
        interactive: any(named: 'interactive'),
      ),
    );
    verifyNever(() => local.discard(any()));
  });

  test(
    'copies asks interactively and latest silently, for the newest',
    () async {
      final copies = [sampleCopy(id: 'copy-2'), sampleCopy(id: 'copy-1')];
      when(
        () => remote.copies(interactive: any(named: 'interactive')),
      ).thenAnswer((_) async => copies);

      expect(
        await repository.copies(),
        Right<Failure, List<BackupCopy>>(copies),
      );
      verify(() => remote.copies(interactive: true)).called(1);

      expect(
        await repository.latest(),
        Right<Failure, BackupCopy?>(copies.first),
      );
      verify(() => remote.copies(interactive: false)).called(1);
    },
  );

  test('latest is null with no copies, and copies fail as Lefts', () async {
    when(() => remote.copies(interactive: false)).thenAnswer((_) async => []);

    expect(await repository.latest(), const Right<Failure, BackupCopy?>(null));

    when(
      () => remote.copies(interactive: false),
    ).thenThrow(const UnauthorizedFailure('Drive is not authorized.'));
    when(
      () => remote.copies(interactive: true),
    ).thenThrow(const NetworkFailure('No internet connection.'));

    expect(
      await repository.latest(),
      _failed<BackupCopy?>(isA<UnauthorizedFailure>()),
    );
    expect(
      await repository.copies(),
      _failed<List<BackupCopy>>(isA<NetworkFailure>()),
    );
  });

  test(
    'restore downloads the copy into a scratch file, restores it and deletes it',
    () async {
      when(() => remote.download(_copy, _scratch)).thenAnswer((_) async {});
      when(() => local.restore(_scratch)).thenAnswer((_) async {});

      expect(await repository.restore(_copy), const Right<Failure, Unit>(unit));
      verifyInOrder([
        () => local.scratchFile(),
        () => remote.download(_copy, _scratch),
        () => local.restore(_scratch),
        () => local.discard(_scratch),
      ]);
    },
  );

  test(
    'a failed download restores nothing and deletes the scratch file',
    () async {
      when(() => remote.download(_copy, _scratch)).thenThrow(
        const InvalidBackupFailure('The download is not the copy\'s size.'),
      );

      expect(
        await repository.restore(_copy),
        _failed<Unit>(isA<InvalidBackupFailure>()),
      );
      verifyNever(() => local.restore(any()));
      verify(() => local.discard(_scratch)).called(1);
    },
  );

  test('a refused copy is a Left and the scratch file is deleted', () async {
    when(() => remote.download(_copy, _scratch)).thenAnswer((_) async {});
    when(() => local.restore(_scratch)).thenThrow(
      const IncompatibleBackupFailure('The copy is another schema version.'),
    );

    expect(
      await repository.restore(_copy),
      _failed<Unit>(isA<IncompatibleBackupFailure>()),
    );
    verify(() => local.discard(_scratch)).called(1);
  });
}
