import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/features/settings/view_model/shop_cubit.dart';
import 'package:oil/features/settings/view_model/shop_state.dart';

import '../../../support/settings.dart';

const _failure = DatabaseFailure('x');

void main() {
  late MockSettingsRepository repository;
  late ShopCubit cubit;
  late List<ShopState> states;

  Future<Either<Failure, Unit>> anyUpdate() => repository.updateShop(
    name: any(named: 'name'),
    phone: any(named: 'phone'),
    address: any(named: 'address'),
  );

  void answer(Future<Either<Failure, Unit>> Function() result) =>
      when(anyUpdate).thenAnswer((_) => result());

  setUp(() {
    repository = MockSettingsRepository();
    answer(() async => const Right(unit));
    cubit = ShopCubit(repository: repository)..start(sampleSettings());
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  void verifySaved({required String name, String? phone, String? address}) =>
      verify(
        () => repository.updateShop(name: name, phone: phone, address: address),
      ).called(1);

  Iterable<ShopStatus> statuses() => states.map((state) => state.status);

  test('start fills the fields from the stored settings', () {
    expect(
      cubit.state,
      const ShopState(
        name: 'زيوت التحرير',
        phone: '01000000000',
        address: 'شارع التحرير، الجيزة',
      ),
    );
    expect(cubit.state.isBusy, isFalse);
  });

  test('a missing phone and address start empty', () {
    cubit.start(sampleSettings(shopPhone: null, shopAddress: null));

    expect(cubit.state, const ShopState(name: 'زيوت التحرير'));
  });

  test('an empty or blank name is required and saves nothing', () async {
    for (final text in ['', '   ']) {
      cubit.nameChanged(text);
      await cubit.submit();

      expect(cubit.state.error, FieldError.required, reason: '«$text»');
      expect(cubit.state.status, ShopStatus.editing, reason: '«$text»');
    }

    verifyNever(anyUpdate);
  });

  test('the same blank name again keeps the required error', () async {
    cubit.nameChanged('');
    await cubit.submit();

    cubit.nameChanged('');

    expect(cubit.state.error, FieldError.required);
  });

  test(
    'typing a new name clears the error, and a repeat changes nothing',
    () async {
      cubit.nameChanged('');
      await cubit.submit();
      await settle();
      states.clear();

      cubit.nameChanged('زيوت الهرم');
      cubit.nameChanged('زيوت الهرم');
      cubit.phoneChanged('01000000000');
      cubit.addressChanged('شارع التحرير، الجيزة');
      await settle();

      expect(states, [
        const ShopState(
          name: 'زيوت الهرم',
          phone: '01000000000',
          address: 'شارع التحرير، الجيزة',
        ),
      ]);
    },
  );

  test('a save goes through inProgress to saved', () async {
    await cubit.submit();
    await settle();

    verifySaved(
      name: 'زيوت التحرير',
      phone: '01000000000',
      address: 'شارع التحرير، الجيزة',
    );
    expect(statuses(), [ShopStatus.inProgress, ShopStatus.saved]);
    expect(cubit.state.isBusy, isTrue);
  });

  test('a save trims all three', () async {
    cubit.nameChanged('  زيوت الهرم ');
    cubit.phoneChanged(' 01222222222 ');
    cubit.addressChanged(' شارع الهرم  ');

    await cubit.submit();

    verifySaved(
      name: 'زيوت الهرم',
      phone: '01222222222',
      address: 'شارع الهرم',
    );
  });

  test('a cleared or blank phone and address save as null', () async {
    cubit.phoneChanged('');
    cubit.addressChanged('   ');

    await cubit.submit();

    verifySaved(name: 'زيوت التحرير');
  });

  test('a second tap while saving, or after, saves once', () async {
    final saving = Completer<Either<Failure, Unit>>();
    answer(() => saving.future);

    final first = cubit.submit();
    await cubit.submit();
    saving.complete(const Right(unit));
    await first;
    await cubit.submit();

    verify(anyUpdate).called(1);
  });

  test(
    'a failed save keeps the input, and a second failure fires again',
    () async {
      answer(() async => const Left(_failure));
      cubit.nameChanged(' زيوت الهرم ');

      await cubit.submit();
      await cubit.submit();
      await settle();

      expect(
        statuses().where((status) => status == ShopStatus.failed),
        hasLength(2),
      );
      expect(
        cubit.state,
        const ShopState(
          name: ' زيوت الهرم ',
          phone: '01000000000',
          address: 'شارع التحرير، الجيزة',
          status: ShopStatus.failed,
          failure: _failure,
        ),
      );
      expect(cubit.state.isBusy, isFalse);
    },
  );

  test(
    'closed during the save, it emits nothing and the write still lands',
    () async {
      final saving = Completer<Either<Failure, Unit>>();
      answer(() => saving.future);

      final submitting = cubit.submit();
      await cubit.close();
      saving.complete(const Right(unit));
      await submitting;

      expect(cubit.state.status, ShopStatus.inProgress);
      verifySaved(
        name: 'زيوت التحرير',
        phone: '01000000000',
        address: 'شارع التحرير، الجيزة',
      );
    },
  );
}
