import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/debts/view_model/void_collection_cubit.dart';
import 'package:oil/features/debts/view_model/void_collection_state.dart';

import '../../../support/debts.dart';

void main() {
  late MockDebtsRepository repository;
  late VoidCollectionCubit cubit;
  late List<VoidCollectionStatus> statuses;

  setUp(() {
    repository = MockDebtsRepository();
    cubit = VoidCollectionCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('confirm voids the collection', () async {
    when(
      () => repository.voidCollection(7),
    ).thenAnswer((_) async => const Right(unit));

    await cubit.confirm(7);
    await settle();

    expect(statuses, [
      VoidCollectionStatus.inProgress,
      VoidCollectionStatus.voided,
    ]);
    verify(() => repository.voidCollection(7)).called(1);
  });

  test('a failure is held and the sheet can try again', () async {
    when(
      () => repository.voidCollection(7),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));

    await cubit.confirm(7);

    expect(cubit.state.status, VoidCollectionStatus.failed);
    expect(cubit.state.failure, isA<DatabaseFailure>());
    expect(cubit.state.isBusy, isFalse);
  });

  test('a second confirm while voiding is ignored', () async {
    final voiding = Completer<Either<Failure, Unit>>();
    when(() => repository.voidCollection(7)).thenAnswer((_) => voiding.future);

    final first = cubit.confirm(7);
    await cubit.confirm(7);
    voiding.complete(const Right(unit));
    await first;

    verify(() => repository.voidCollection(7)).called(1);
  });
}
