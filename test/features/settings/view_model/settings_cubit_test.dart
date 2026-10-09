import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';

import '../../../support/settings.dart';

const _failure = DatabaseFailure('x');

void main() {
  late MockSettingsRepository repository;
  late List<StreamController<Either<Failure, ShopSettings>>> streams;
  late SettingsCubit cubit;
  late List<SettingsState> states;

  setUp(() {
    repository = MockSettingsRepository();
    streams = [];
    when(() => repository.watch()).thenAnswer((_) {
      final controller = StreamController<Either<Failure, ShopSettings>>();
      streams.add(controller);
      return controller.stream;
    });
    cubit = SettingsCubit(repository: repository);
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await cubit.close();
    for (final controller in streams) {
      await controller.close();
    }
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> deliver(Either<Failure, ShopSettings> result) async {
    streams.last.add(result);
    await settle();
  }

  Future<void> load() async {
    cubit.watch();
    await deliver(Right(sampleSettings()));
    states.clear();
  }

  void answer(int value, Future<Either<Failure, Unit>> Function() result) =>
      when(
        () => repository.updateDefaultMinSealed(value),
      ).thenAnswer((_) => result());

  Iterable<SettingsWrite> writes() =>
      states.whereType<SettingsLoaded>().map((state) => state.write);

  test('starts loading, then loads the stored settings', () async {
    expect(cubit.state, const SettingsLoading());
    expect(cubit.state.settings, isNull);

    cubit.watch();
    await deliver(Right(sampleSettings()));

    expect(states, [SettingsLoaded(settings: sampleSettings())]);
    expect(cubit.state.settings, sampleSettings());
  });

  test('a failing stream shows the error', () async {
    cubit.watch();
    await deliver(const Left(_failure));

    expect(states, [const SettingsError(failure: _failure)]);
    expect(cubit.state.settings, isNull);
  });

  test('retry swaps the subscription and loads again', () async {
    cubit.watch();
    await deliver(const Left(_failure));
    final failed = streams.single;

    cubit.watch();

    expect(failed.hasListener, isFalse);
    expect(streams.last.hasListener, isTrue);
    await deliver(Right(sampleSettings()));
    expect(cubit.state, SettingsLoaded(settings: sampleSettings()));
  });

  test(
    'a step saves through inProgress to idle, and the stream redraws it',
    () async {
      answer(4, () async => const Right(unit));
      await load();

      await cubit.setDefaultMinSealed(4);
      await settle();

      verify(() => repository.updateDefaultMinSealed(4)).called(1);
      expect(writes(), [SettingsWrite.inProgress, SettingsWrite.idle]);
      expect(cubit.state, SettingsLoaded(settings: sampleSettings()));

      await deliver(Right(sampleSettings(defaultMinSealed: 4)));
      expect(
        cubit.state,
        SettingsLoaded(settings: sampleSettings(defaultMinSealed: 4)),
      );
    },
  );

  test('0 and 99 are steps like any other', () async {
    answer(0, () async => const Right(unit));
    answer(99, () async => const Right(unit));
    await load();

    await cubit.setDefaultMinSealed(0);
    await cubit.setDefaultMinSealed(SettingsCubit.maxDefaultMinSealed);

    verify(() => repository.updateDefaultMinSealed(0)).called(1);
    verify(() => repository.updateDefaultMinSealed(99)).called(1);
  });

  test('the same value, −1 and 100 write nothing', () async {
    await load();

    for (final value in [3, -1, 100]) {
      await cubit.setDefaultMinSealed(value);
    }
    await settle();

    verifyNever(() => repository.updateDefaultMinSealed(any()));
    expect(states, isEmpty);
  });

  test('a step before the settings load writes nothing', () async {
    await cubit.setDefaultMinSealed(4);

    cubit.watch();
    await deliver(const Left(_failure));
    await cubit.setDefaultMinSealed(4);
    await settle();

    verifyNever(() => repository.updateDefaultMinSealed(any()));
    expect(states, [const SettingsError(failure: _failure)]);
  });

  test(
    'a failed step carries the failure, and a second one fires again',
    () async {
      answer(4, () async => const Left(_failure));
      await load();

      await cubit.setDefaultMinSealed(4);
      await cubit.setDefaultMinSealed(4);
      await settle();

      expect(writes(), [
        SettingsWrite.inProgress,
        SettingsWrite.failed,
        SettingsWrite.inProgress,
        SettingsWrite.failed,
      ]);
      expect(
        cubit.state,
        SettingsLoaded(
          settings: sampleSettings(),
          write: SettingsWrite.failed,
          writeFailure: _failure,
        ),
      );
    },
  );

  test('a stream emission keeps the write status', () async {
    answer(4, () async => const Left(_failure));
    await load();
    await cubit.setDefaultMinSealed(4);

    await deliver(Right(sampleSettings(shopName: 'زيوت الهرم')));

    expect(
      cubit.state,
      SettingsLoaded(
        settings: sampleSettings(shopName: 'زيوت الهرم'),
        write: SettingsWrite.failed,
        writeFailure: _failure,
      ),
    );
  });

  test('a step that lands on a failed stream keeps the error', () async {
    final saving = Completer<Either<Failure, Unit>>();
    answer(4, () => saving.future);
    await load();

    final stepping = cubit.setDefaultMinSealed(4);
    await deliver(const Left(_failure));
    saving.complete(const Right(unit));
    await stepping;

    expect(cubit.state, const SettingsError(failure: _failure));
  });

  test('a step that lands after close emits nothing', () async {
    final saving = Completer<Either<Failure, Unit>>();
    answer(4, () => saving.future);
    await load();

    final stepping = cubit.setDefaultMinSealed(4);
    await cubit.close();
    saving.complete(const Right(unit));
    await stepping;

    expect(
      cubit.state,
      SettingsLoaded(
        settings: sampleSettings(),
        write: SettingsWrite.inProgress,
      ),
    );
  });

  test('close cancels the subscription', () async {
    cubit.watch();
    await cubit.close();

    expect(streams.single.hasListener, isFalse);
  });
}
