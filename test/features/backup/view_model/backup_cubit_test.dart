import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/backup/data/backup_repository.dart';
import 'package:oil/features/backup/model/backup_copy.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../support/backup.dart';
import '../../../support/hydrated_storage_stub.dart';

const _offline = NetworkFailure('x');
const _timeout = TimeoutFailure('x');
const _unauthorized = UnauthorizedFailure('x');
const _cancelled = CancelledFailure('x');
const _server = ServerFailure('x');
const _invalid = InvalidBackupFailure('x');

final _today = DateTime(2026, 10, 10);
final _older = sampleCopy(id: 'copy-1', createdAt: DateTime(2026, 10, 9, 14));
final _copy = sampleCopy(id: 'copy-2', createdAt: DateTime(2026, 10, 10, 9));

const _debounce = Duration(milliseconds: 20);

Future<void> _pastDebounce() => Future<void>.delayed(_debounce * 3);

const _linked = {'lastBackupAt': null, 'linked': true, 'pending': false};
const _linkedPending = {'lastBackupAt': null, 'linked': true, 'pending': true};

void main() {
  late MockBackupRepository repository;
  late StreamController<Either<Failure, Unit>> changes;
  late StreamController<Either<Failure, bool>> online;
  late DateTime clock;
  late InMemoryStorage storage;
  late List<BackupState> states;

  setUpAll(() => registerFallbackValue(sampleCopy()));

  setUp(() {
    repository = MockBackupRepository();
    changes = StreamController();
    online = StreamController();
    clock = DateTime(2026, 10, 10, 9, 30);
    states = [];
    when(() => repository.watchChanges()).thenAnswer((_) => changes.stream);
    when(() => repository.watchOnline()).thenAnswer((_) => online.stream);
    when(() => repository.latest()).thenAnswer((_) async => const Right(null));
  });

  BackupCubit build([
    Map<String, dynamic>? stored,
    Duration debounce = BackupCubit.quiet,
  ]) {
    storage = installHydratedStorageStub(
      stored == null ? null : {'BackupCubit': stored},
    );
    final cubit = BackupCubit(
      repository: repository,
      now: () => clock,
      debounce: debounce,
    );
    addTearDown(cubit.close);
    cubit.stream.listen(states.add);
    cubit.start();
    return cubit;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<List<BackupStatus>> statuses() async {
    await settle();
    return [for (final state in states) state.status];
  }

  void uploads({
    required bool interactive,
    required Either<Failure, BackupCopy> result,
  }) => when(
    () => repository.backUp(interactive: interactive),
  ).thenAnswer((_) async => result);

  void lists(Either<Failure, List<BackupCopy>> result) =>
      when(() => repository.copies()).thenAnswer((_) async => result);

  void verifyNoUpload() => verifyNever(
    () => repository.backUp(interactive: any(named: 'interactive')),
  );

  group('the state', () {
    test('checking through restoring are busy, the rest not', () {
      expect(
        [
          for (final status in BackupStatus.values)
            BackupState(today: _today, status: status).isBusy,
        ],
        [false, true, true, true, true, true, true, true, false, false, false],
      );
    });

    test('only a linked install with changes and nothing running is due', () {
      final due = BackupState(today: _today, linked: true, pending: true);

      expect(due.isDue, isTrue);
      expect(due.copyWith(linked: false).isDue, isFalse);
      expect(due.copyWith(pending: false).isDue, isFalse);
      expect(
        [
          for (final status in BackupStatus.values)
            due.copyWith(status: status).isDue,
        ],
        [
          true,
          false,
          false,
          false,
          false,
          false,
          false,
          false,
          true,
          true,
          true,
        ],
      );
    });

    test('copyWith keeps failure and copies unless the status changes', () {
      final found = BackupState(
        today: _today,
        status: BackupStatus.found,
        copies: [_copy],
      );
      final failed = BackupState(
        today: _today,
        status: BackupStatus.failed,
        failure: _server,
      );

      expect(found.copyWith(pending: true).copies, [_copy]);
      expect(found.copyWith(status: BackupStatus.idle).copies, isEmpty);
      expect(failed.copyWith(pending: true).failure, same(_server));
      expect(failed.copyWith(status: BackupStatus.idle).failure, isNull);
    });
  });

  group('hydration', () {
    test(
      'restores the last backup, linked, pending and health under its prefix',
      () {
        const stored = {
          'lastBackupAt': '2026-10-10T07:00:00.000Z',
          'linked': true,
          'pending': true,
          'health': 'failed',
        };
        installHydratedStorageStub({'BackupCubit': stored});

        final cubit = BackupCubit(repository: repository, now: () => clock);
        addTearDown(cubit.close);

        expect(cubit.storagePrefix, 'BackupCubit');
        expect(
          cubit.state,
          BackupState(
            today: _today,
            lastBackupAt: DateTime.utc(2026, 10, 10, 7).toLocal(),
            linked: true,
            pending: true,
            health: BackupHealth.failed,
          ),
        );
        expect(cubit.toJson(cubit.state), stored);
      },
    );

    test(
      'a state stored before health was kept, or with an unknown one, reads ok',
      () {
        for (final health in [null, 'stale', 3]) {
          installHydratedStorageStub({
            'BackupCubit': {
              'lastBackupAt': null,
              'linked': true,
              'pending': true,
              'health': ?health,
            },
          });

          final cubit = BackupCubit(repository: repository, now: () => clock);
          addTearDown(cubit.close);

          expect(
            cubit.state,
            BackupState(today: _today, linked: true, pending: true),
            reason: '$health',
          );
        }
      },
    );

    test('a bad shape starts unlinked with nothing pending', () {
      for (final stored in [
        <String, dynamic>{},
        {'lastBackupAt': 42, 'linked': true, 'pending': true},
        {'lastBackupAt': null, 'linked': 'yes', 'pending': true},
        {'lastBackupAt': null, 'linked': true},
      ]) {
        installHydratedStorageStub({'BackupCubit': stored});

        final cubit = BackupCubit(repository: repository, now: () => clock);
        addTearDown(cubit.close);

        expect(cubit.state, BackupState(today: _today), reason: '$stored');
      }
    });
  });

  group('pending', () {
    test('a change marks pending once and stores it', () async {
      build();

      changes
        ..add(const Right(unit))
        ..add(const Right(unit));
      await settle();

      expect(states, [BackupState(today: _today, pending: true)]);
      expect(storage.read('BackupCubit'), {
        'lastBackupAt': null,
        'linked': false,
        'pending': true,
        'health': 'ok',
      });
    });

    test('a pause backs up a linked install with changes, silently', () async {
      uploads(interactive: false, result: Right(_copy));
      final cubit = build(_linked);

      changes.add(const Right(unit));
      await settle();
      cubit.appPaused();
      await settle();

      verify(() => repository.backUp(interactive: false)).called(1);
      expect(await statuses(), [
        BackupStatus.idle,
        BackupStatus.autoBackingUp,
        BackupStatus.idle,
      ]);
      expect(
        cubit.state,
        BackupState(today: _today, lastBackupAt: _copy.createdAt, linked: true),
      );
    });

    test('a pause without changes uploads nothing', () async {
      final cubit = build(_linked);

      cubit.appPaused();
      await settle();

      verifyNoUpload();
    });

    test('a pause on an unlinked install uploads nothing', () async {
      final cubit = build();
      changes.add(const Right(unit));
      await settle();

      cubit.appPaused();
      await settle();

      verifyNoUpload();
    });

    test('a linked install with changes backs up when it starts', () async {
      uploads(interactive: false, result: Right(_copy));
      final cubit = build(_linkedPending);
      await settle();

      verify(() => repository.backUp(interactive: false)).called(1);
      verifyNever(() => repository.latest());
      expect(await statuses(), [BackupStatus.autoBackingUp, BackupStatus.idle]);
      expect(cubit.state.pending, isFalse);
    });

    test(
      'a write during an upload keeps pending and the running status',
      () async {
        final upload = Completer<Either<Failure, BackupCopy>>();
        when(
          () => repository.backUp(interactive: true),
        ).thenAnswer((_) => upload.future);
        final cubit = build(_linked);

        final tapping = cubit.backUp();
        changes.add(const Right(unit));
        await settle();

        expect(cubit.state.status, BackupStatus.backingUp);
        expect(cubit.state.pending, isTrue);

        upload.complete(Right(_copy));
        await tapping;

        expect(
          cubit.state,
          BackupState(
            today: _today,
            lastBackupAt: _copy.createdAt,
            linked: true,
            pending: true,
            status: BackupStatus.backedUp,
          ),
        );
      },
    );

    test(
      'a write during a silent upload of pending changes keeps pending',
      () async {
        final upload = Completer<Either<Failure, BackupCopy>>();
        when(
          () => repository.backUp(interactive: false),
        ).thenAnswer((_) => upload.future);
        final cubit = build(_linkedPending);
        await settle();

        changes.add(const Right(unit));
        await settle();
        upload.complete(Right(_copy));
        await settle();

        expect(
          cubit.state,
          BackupState(
            today: _today,
            lastBackupAt: _copy.createdAt,
            linked: true,
            pending: true,
          ),
        );
      },
    );

    test(
      'resuming moves today and backs up a linked install with changes',
      () async {
        uploads(interactive: false, result: Right(_copy));
        final cubit = build(_linked);
        changes.add(const Right(unit));
        await settle();

        cubit.appResumed();
        await settle();
        verify(() => repository.backUp(interactive: false)).called(1);

        clock = DateTime(2026, 10, 11, 8);
        cubit.appResumed();
        await settle();

        verifyNoUpload();
        expect(
          cubit.state,
          BackupState(
            today: DateTime(2026, 10, 11),
            lastBackupAt: _copy.createdAt,
            linked: true,
          ),
        );
      },
    );

    test('changes wait half a minute after the last one by default', () {
      expect(BackupCubit.quiet, const Duration(seconds: 30));
    });

    test('a linked install backs up silently once changes settle', () async {
      uploads(interactive: false, result: Right(_copy));
      final cubit = build(_linked, _debounce);

      changes.add(const Right(unit));
      await settle();
      changes.add(const Right(unit));
      await settle();

      verifyNoUpload();

      await _pastDebounce();

      verify(() => repository.backUp(interactive: false)).called(1);
      expect(
        cubit.state,
        BackupState(today: _today, lastBackupAt: _copy.createdAt, linked: true),
      );
    });

    test('each change restarts the wait', () async {
      const wait = Duration(milliseconds: 400);
      uploads(interactive: false, result: Right(_copy));
      build(_linked, wait);

      changes.add(const Right(unit));
      await Future<void>.delayed(const Duration(milliseconds: 240));
      changes.add(const Right(unit));
      await Future<void>.delayed(const Duration(milliseconds: 280));

      verifyNoUpload();

      await Future<void>.delayed(const Duration(milliseconds: 300));

      verify(() => repository.backUp(interactive: false)).called(1);
    });

    test('changes on an unlinked install never back up', () async {
      build(null, _debounce);

      changes.add(const Right(unit));
      await _pastDebounce();

      verifyNoUpload();
    });

    test('a change during an upload backs up once the upload ends', () async {
      final upload = Completer<Either<Failure, BackupCopy>>();
      when(
        () => repository.backUp(interactive: true),
      ).thenAnswer((_) => upload.future);
      uploads(interactive: false, result: Right(_copy));
      final cubit = build(_linked, _debounce);

      final tapping = cubit.backUp();
      changes.add(const Right(unit));
      await _pastDebounce();

      verifyNever(() => repository.backUp(interactive: false));

      upload.complete(Right(_older));
      await tapping;
      await _pastDebounce();

      verify(() => repository.backUp(interactive: false)).called(1);
      expect(cubit.state.pending, isFalse);
    });

    for (final (why, away, uploadsAfter) in [
      ('after leaving the app is copied as soon as', true, 2),
      ('while the app shows still waits for the quiet time after', false, 1),
    ]) {
      test('a change made during an upload $why it ends', () async {
        final upload = Completer<Either<Failure, BackupCopy>>();
        final answers = [
          upload.future,
          Future.value(Right<Failure, BackupCopy>(_copy)),
        ];
        when(
          () => repository.backUp(interactive: false),
        ).thenAnswer((_) => answers.removeAt(0));
        final cubit = build(_linkedPending);
        await settle();

        changes.add(const Right(unit));
        await settle();
        cubit.appPaused();
        if (!away) cubit.appResumed();
        upload.complete(Right(_older));
        await settle();
        await settle();

        verify(
          () => repository.backUp(interactive: false),
        ).called(uploadsAfter);
        expect(cubit.state.pending, !away);
      });
    }

    test(
      'closing drops a backup still waiting for changes to settle',
      () async {
        final cubit = build(_linked, _debounce);

        changes.add(const Right(unit));
        await settle();
        await cubit.close();
        await _pastDebounce();

        verifyNoUpload();
      },
    );

    test('resuming the same day without a link emits nothing', () async {
      final cubit = build();

      cubit.appResumed();
      await settle();

      expect(states, isEmpty);
      verifyNoUpload();
    });
  });

  for (final failure in [_offline, _timeout]) {
    group('a silent ${failure.runtimeType}', () {
      test('turns health offline and keeps pending and linked', () async {
        uploads(interactive: false, result: Left(failure));
        final cubit = build(_linkedPending);
        await settle();
        cubit.appPaused();
        await settle();

        expect(
          cubit.state,
          BackupState(
            today: _today,
            linked: true,
            pending: true,
            health: BackupHealth.offline,
          ),
        );
        verify(() => repository.backUp(interactive: false)).called(2);
        verify(() => repository.watchOnline()).called(1);
        expect(online.hasListener, isTrue);
      });

      test('retries once per return online on one subscription', () async {
        online.onListen = () => online.add(const Right(true));
        uploads(interactive: false, result: Left(failure));
        final cubit = build(_linkedPending);
        await settle();

        verify(() => repository.backUp(interactive: false)).called(2);

        online
          ..add(const Right(false))
          ..add(const Right(true));
        await settle();

        verify(() => repository.backUp(interactive: false)).called(1);
        verify(() => repository.watchOnline()).called(1);

        uploads(interactive: false, result: Right(_copy));
        online
          ..add(const Right(false))
          ..add(const Right(true));
        await settle();

        verify(() => repository.backUp(interactive: false)).called(1);
        expect(online.hasListener, isFalse);
        expect(
          cubit.state,
          BackupState(
            today: _today,
            lastBackupAt: _copy.createdAt,
            linked: true,
          ),
        );
      });
    });
  }

  test('a second offline episode subscribes again', () async {
    final episodes = <StreamController<Either<Failure, bool>>>[];
    when(() => repository.watchOnline()).thenAnswer((_) {
      final episode = StreamController<Either<Failure, bool>>();
      episodes.add(episode);
      return episode.stream;
    });
    uploads(interactive: false, result: const Left(_offline));
    final cubit = build(_linkedPending);
    await settle();
    uploads(interactive: false, result: Right(_copy));
    episodes.single.add(const Right(true));
    await settle();

    expect(cubit.state.health, BackupHealth.ok);
    expect(episodes.single.hasListener, isFalse);

    uploads(interactive: false, result: const Left(_offline));
    changes.add(const Right(unit));
    await settle();
    cubit.appPaused();
    await settle();

    expect(cubit.state.health, BackupHealth.offline);
    expect(episodes, hasLength(2));
    expect(episodes.last.hasListener, isTrue);

    uploads(interactive: false, result: Right(_copy));
    episodes.last.add(const Right(true));
    await settle();

    verify(() => repository.watchOnline()).called(2);
    verify(() => repository.backUp(interactive: false)).called(4);
    expect(cubit.state.health, BackupHealth.ok);
    expect(cubit.state.pending, isFalse);
  });

  for (final tapped in [false, true]) {
    test('a pause, a resume and a return online during a '
        '${tapped ? 'tapped' : 'silent'} upload start no second one', () async {
      uploads(interactive: false, result: const Left(_offline));
      final cubit = build(_linkedPending);
      await settle();
      final upload = Completer<Either<Failure, BackupCopy>>();
      when(
        () => repository.backUp(interactive: tapped),
      ).thenAnswer((_) => upload.future);

      final tapping = tapped ? cubit.backUp() : Future<void>.value();
      if (!tapped) online.add(const Right(true));
      await settle();
      expect(
        cubit.state.status,
        tapped ? BackupStatus.backingUp : BackupStatus.autoBackingUp,
      );

      cubit
        ..appPaused()
        ..appResumed();
      online.add(const Right(true));
      await settle();

      verify(
        () => repository.backUp(interactive: any(named: 'interactive')),
      ).called(2);

      upload.complete(Right(_copy));
      await tapping;
      await settle();

      verifyNoUpload();
      expect(cubit.state.pending, isFalse);
    });
  }

  test('back online after a tapped NetworkFailure retries silently', () async {
    uploads(interactive: true, result: const Left(_offline));
    uploads(interactive: false, result: Right(_copy));
    final cubit = build(_linked);
    changes.add(const Right(unit));
    await settle();

    await cubit.backUp();

    expect(cubit.state.status, BackupStatus.failed);
    expect(cubit.state.health, BackupHealth.offline);

    online.add(const Right(true));
    await settle();

    verify(() => repository.backUp(interactive: false)).called(1);
    expect(cubit.state.status, BackupStatus.idle);
    expect(cubit.state.health, BackupHealth.ok);
  });

  test('a silent UnauthorizedFailure turns health failed, no subscription, '
      'and the next pause tries again', () async {
    uploads(interactive: false, result: const Left(_unauthorized));
    final cubit = build(_linkedPending);
    await settle();

    expect(
      cubit.state,
      BackupState(
        today: _today,
        linked: true,
        pending: true,
        health: BackupHealth.failed,
      ),
    );
    verifyNever(() => repository.watchOnline());

    cubit.appPaused();
    await settle();

    verify(() => repository.backUp(interactive: false)).called(2);
  });

  test('a tap after it uploads interactively without checking', () async {
    uploads(interactive: false, result: const Left(_unauthorized));
    uploads(interactive: true, result: Right(_copy));
    final cubit = build(_linkedPending);
    await settle();
    states.clear();

    await cubit.backUp();

    verifyNever(() => repository.copies());
    expect(await statuses(), [BackupStatus.backingUp, BackupStatus.backedUp]);
    expect(
      cubit.state,
      BackupState(
        today: _today,
        lastBackupAt: _copy.createdAt,
        linked: true,
        status: BackupStatus.backedUp,
      ),
    );
  });

  group('a tap on a linked install', () {
    test('backs up, and a second tap while busy calls nothing', () async {
      final upload = Completer<Either<Failure, BackupCopy>>();
      when(
        () => repository.backUp(interactive: true),
      ).thenAnswer((_) => upload.future);
      final cubit = build(_linked);

      final tapping = cubit.backUp();
      await cubit.backUp();
      await cubit.chooseCopy();
      cubit.appPaused();
      upload.complete(Right(_copy));
      await tapping;

      verify(() => repository.backUp(interactive: true)).called(1);
      verifyNever(() => repository.backUp(interactive: false));
      verifyNever(() => repository.copies());
      expect(await statuses(), [BackupStatus.backingUp, BackupStatus.backedUp]);
    });

    test('ends failed on UnauthorizedFailure, health unchanged', () async {
      uploads(interactive: true, result: const Left(_unauthorized));
      final cubit = build(_linked);

      await cubit.backUp();

      expect(
        cubit.state,
        BackupState(
          today: _today,
          linked: true,
          status: BackupStatus.failed,
          failure: _unauthorized,
        ),
      );
      verifyNever(() => repository.watchOnline());
    });

    test('ends idle when cancelled, health unchanged', () async {
      uploads(interactive: true, result: const Left(_cancelled));
      final cubit = build(_linked);

      await cubit.backUp();

      expect(await statuses(), [BackupStatus.backingUp, BackupStatus.idle]);
      expect(cubit.state, BackupState(today: _today, linked: true));
    });

    test('ends failed with health failed on any other failure', () async {
      uploads(interactive: true, result: const Left(_server));
      final cubit = build(_linked);

      await cubit.backUp();

      expect(
        cubit.state,
        BackupState(
          today: _today,
          linked: true,
          health: BackupHealth.failed,
          status: BackupStatus.failed,
          failure: _server,
        ),
      );
    });
  });

  for (final (silent, health) in [
    (_server, BackupHealth.failed),
    (_offline, BackupHealth.offline),
  ]) {
    for (final tapped in [_unauthorized, _cancelled]) {
      test(
        'a tapped ${tapped.runtimeType} leaves health ${health.name}',
        () async {
          uploads(interactive: false, result: Left(silent));
          uploads(interactive: true, result: Left(tapped));
          final cubit = build(_linkedPending);
          await settle();

          expect(cubit.state.health, health);

          await cubit.backUp();

          expect(cubit.state.health, health);
          verify(() => repository.backUp(interactive: true)).called(1);
        },
      );
    }
  }

  group('the first tap on an unlinked install', () {
    test('with copies on Drive asks first and uploads nothing', () async {
      lists(Right([_copy, _older]));
      final cubit = build();

      await cubit.backUp();

      expect(await statuses(), [BackupStatus.checking, BackupStatus.found]);
      expect(
        cubit.state,
        BackupState(
          today: _today,
          status: BackupStatus.found,
          copies: [_copy, _older],
        ),
      );
      verifyNoUpload();
    });

    test('with none links and uploads', () async {
      lists(const Right([]));
      uploads(interactive: true, result: Right(_copy));
      final cubit = build();

      await cubit.backUp();

      expect(await statuses(), [
        BackupStatus.checking,
        BackupStatus.backingUp,
        BackupStatus.backedUp,
      ]);
      expect(states[1].linked, isTrue);
      expect(cubit.state.lastBackupAt, _copy.createdAt);
    });

    test(
      'ends failed when the list fails: no upload, still unlinked',
      () async {
        lists(const Left(_offline));
        final cubit = build();

        await cubit.backUp();

        expect(
          cubit.state,
          BackupState(
            today: _today,
            status: BackupStatus.failed,
            failure: _offline,
          ),
        );
        verifyNoUpload();
        verifyNever(() => repository.watchOnline());
      },
    );

    test('ends idle when the picker is cancelled', () async {
      lists(const Left(_cancelled));
      final cubit = build();

      await cubit.backUp();

      expect(await statuses(), [BackupStatus.checking, BackupStatus.idle]);
      expect(cubit.state, BackupState(today: _today));
    });

    test('backUpOver from the question links and uploads', () async {
      lists(Right([_older]));
      uploads(interactive: true, result: Right(_copy));
      final cubit = build();

      await cubit.backUp();
      await cubit.backUpOver();

      expect(await statuses(), [
        BackupStatus.checking,
        BackupStatus.found,
        BackupStatus.backingUp,
        BackupStatus.backedUp,
      ]);
      expect(
        cubit.state,
        BackupState(
          today: _today,
          lastBackupAt: _copy.createdAt,
          linked: true,
          status: BackupStatus.backedUp,
        ),
      );
    });

    test('restoreInstead chooses among the same copies', () async {
      lists(Right([_copy, _older]));
      final cubit = build();

      await cubit.backUp();
      cubit.restoreInstead();

      verify(() => repository.copies()).called(1);
      expect(
        cubit.state,
        BackupState(
          today: _today,
          status: BackupStatus.choosing,
          copies: [_copy, _older],
        ),
      );
    });

    test('a dismissed question or a cancelled restore stays unlinked, '
        'and a later pause uploads nothing', () async {
      lists(Right([_copy]));
      final cubit = build();
      changes.add(const Right(unit));
      await settle();

      await cubit.backUp();
      cubit.cancelRestore();
      cubit.appPaused();
      await cubit.backUp();
      cubit.restoreInstead();
      cubit.cancelRestore();
      cubit.appPaused();
      await cubit.chooseCopy();
      cubit.cancelRestore();
      cubit.appPaused();
      await settle();

      expect(cubit.state, BackupState(today: _today, pending: true));
      verifyNoUpload();
    });
  });

  group('restore', () {
    test('chooseCopy lists the copies to choose from', () async {
      lists(Right([_copy, _older]));
      final cubit = build();

      await cubit.chooseCopy();

      expect(await statuses(), [BackupStatus.listing, BackupStatus.choosing]);
      expect(cubit.state.copies, [_copy, _older]);
    });

    test('chooseCopy ends failed, or idle when cancelled', () async {
      lists(const Left(_server));
      final cubit = build();

      await cubit.chooseCopy();

      expect(
        cubit.state,
        BackupState(
          today: _today,
          status: BackupStatus.failed,
          failure: _server,
        ),
      );

      lists(const Left(_cancelled));
      await cubit.chooseCopy();

      expect(cubit.state, BackupState(today: _today));
    });

    test(
      'a restore that links the install copies its tables once they settle',
      () async {
        lists(Right([_copy, _older]));
        when(() => repository.restore(_older)).thenAnswer((_) async {
          changes.add(const Right(unit));
          await settle();
          return const Right(unit);
        });
        uploads(interactive: false, result: Right(_copy));
        final cubit = build(null, _debounce);

        await cubit.chooseCopy();
        await cubit.restore(_older);
        await _pastDebounce();

        verify(() => repository.backUp(interactive: false)).called(1);
        expect(cubit.state.pending, isFalse);
      },
    );

    test('restores the chosen copy and links the install', () async {
      lists(Right([_copy, _older]));
      when(
        () => repository.restore(_older),
      ).thenAnswer((_) async => const Right(unit));
      final cubit = build();

      await cubit.chooseCopy();
      await cubit.restore(_older);

      verify(() => repository.restore(_older)).called(1);
      expect(await statuses(), [
        BackupStatus.listing,
        BackupStatus.choosing,
        BackupStatus.restoring,
        BackupStatus.restored,
      ]);
      expect(
        cubit.state,
        BackupState(today: _today, linked: true, status: BackupStatus.restored),
      );
    });

    test('a good restore clears an earlier failure', () async {
      lists(Right([_copy]));
      when(
        () => repository.restore(_copy),
      ).thenAnswer((_) async => const Right(unit));
      final cubit = build({..._linked, 'health': 'failed'});

      await cubit.chooseCopy();
      await cubit.restore(_copy);

      expect(cubit.state.health, BackupHealth.ok);
      expect(cubit.state.status, BackupStatus.restored);
    });

    test('a failed restore ends failed and stays unlinked', () async {
      lists(Right([_copy]));
      when(
        () => repository.restore(_copy),
      ).thenAnswer((_) async => const Left(_invalid));
      final cubit = build();

      await cubit.chooseCopy();
      await cubit.restore(_copy);

      expect(
        cubit.state,
        BackupState(
          today: _today,
          status: BackupStatus.failed,
          failure: _invalid,
        ),
      );
    });

    test(
      'cancelRestore returns to idle so the same list can open again',
      () async {
        lists(Right([_copy]));
        final cubit = build();

        await cubit.chooseCopy();
        cubit.cancelRestore();
        await cubit.chooseCopy();

        expect(await statuses(), [
          BackupStatus.listing,
          BackupStatus.choosing,
          BackupStatus.idle,
          BackupStatus.listing,
          BackupStatus.choosing,
        ]);
      },
    );

    test('nothing restores, uploads or cancels outside its status', () async {
      final cubit = build();

      await cubit.restore(_copy);
      await cubit.backUpOver();
      cubit.restoreInstead();
      cubit.cancelRestore();
      await settle();

      expect(states, isEmpty);
      verifyNever(() => repository.restore(any()));
      verifyNoUpload();
    });
  });

  group('the last backup on start', () {
    test('a newer copy on Drive moves it forward', () async {
      when(() => repository.latest()).thenAnswer((_) async => Right(_copy));
      final cubit = build({
        ..._linked,
        'lastBackupAt': _older.createdAt.toUtc().toIso8601String(),
      });
      await settle();

      expect(cubit.state.lastBackupAt, _copy.createdAt);
    });

    for (final (name, result) in [
      ('an older copy', Right<Failure, BackupCopy?>(_older)),
      ('no copy', const Right<Failure, BackupCopy?>(null)),
      ('a failure', const Left<Failure, BackupCopy?>(_offline)),
    ]) {
      test('$name changes nothing', () async {
        when(() => repository.latest()).thenAnswer((_) async => result);
        final cubit = build({
          ..._linked,
          'lastBackupAt': _copy.createdAt.toUtc().toIso8601String(),
        });
        await settle();

        verify(() => repository.latest()).called(1);
        expect(cubit.state.lastBackupAt, _copy.createdAt);
        expect(states, isEmpty);
      });
    }

    test('an unlinked install never reads Drive', () async {
      build();
      await settle();

      verifyNever(() => repository.latest());
      verifyNever(() => repository.copies());
      verifyNoUpload();
    });
  });

  test('a call that lands after close emits nothing', () async {
    final upload = Completer<Either<Failure, BackupCopy>>();
    when(
      () => repository.backUp(interactive: true),
    ).thenAnswer((_) => upload.future);
    final cubit = build(_linked);

    final tapping = cubit.backUp();
    await cubit.close();
    upload.complete(Right(_copy));
    await tapping;

    expect(await statuses(), [BackupStatus.backingUp]);
  });

  test('close cancels both subscriptions', () async {
    uploads(interactive: false, result: const Left(_offline));
    final cubit = build(_linkedPending);
    await settle();

    expect(changes.hasListener, isTrue);
    expect(online.hasListener, isTrue);

    await cubit.close();

    expect(changes.hasListener, isFalse);
    expect(online.hasListener, isFalse);
  });

  test('the note promises the copies the repository keeps', () {
    expect(BackupRepository.keptCopies, 3);
    for (final code in ['ar', 'en']) {
      expect(
        lookupAppLocalizations(Locale(code)).backupNote,
        contains('${BackupRepository.keptCopies}'),
      );
    }
  });
}
