import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/sales/model/void_preview.dart';
import 'package:oil/features/sales/view_model/void_sale_cubit.dart';
import 'package:oil/features/sales/view_model/void_sale_state.dart';

import '../../../support/sales.dart';

final _preview = VoidPreview(customerName: 'محمد فتحي', hasCollections: false);

void main() {
  late MockSalesRepository repository;
  late VoidSaleCubit cubit;
  late List<VoidSaleStatus> statuses;

  setUp(() {
    repository = MockSalesRepository();
    cubit = VoidSaleCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('load reads the preview', () async {
    when(
      () => repository.voidPreview(1065),
    ).thenAnswer((_) async => Right(_preview));

    await cubit.load(1065);

    expect(
      cubit.state,
      VoidSaleState(status: VoidSaleStatus.ready, preview: _preview),
    );
  });

  test('a failed load has no preview', () async {
    when(
      () => repository.voidPreview(1065),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));

    await cubit.load(1065);

    expect(cubit.state.status, VoidSaleStatus.failed);
    expect(cubit.state.preview, isNull);
    expect(cubit.state.failure, isA<DatabaseFailure>());
  });

  test('confirm voids the previewed sale', () async {
    when(
      () => repository.voidPreview(1065),
    ).thenAnswer((_) async => Right(_preview));
    when(
      () => repository.voidSale(1065),
    ).thenAnswer((_) async => const Right(unit));
    await cubit.load(1065);

    await cubit.confirm();
    await settle();

    expect(
      statuses,
      containsAllInOrder([VoidSaleStatus.inProgress, VoidSaleStatus.voided]),
    );
    verify(() => repository.voidSale(1065)).called(1);
  });

  test('a failed void keeps the preview so it can be tried again', () async {
    when(
      () => repository.voidPreview(1065),
    ).thenAnswer((_) async => Right(_preview));
    when(
      () => repository.voidSale(1065),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await cubit.load(1065);

    await cubit.confirm();

    expect(cubit.state.status, VoidSaleStatus.failed);
    expect(cubit.state.preview, _preview);
    expect(cubit.state.isBusy, isFalse);
  });

  test('a second confirm while voiding is ignored', () async {
    final voiding = Completer<Either<Failure, Unit>>();
    when(
      () => repository.voidPreview(1065),
    ).thenAnswer((_) async => Right(_preview));
    when(() => repository.voidSale(1065)).thenAnswer((_) => voiding.future);
    await cubit.load(1065);

    final first = cubit.confirm();
    await cubit.confirm();
    voiding.complete(const Right(unit));
    await first;

    verify(() => repository.voidSale(1065)).called(1);
  });

  test('confirm before a preview does nothing', () async {
    await cubit.confirm();

    verifyNever(() => repository.voidSale(any()));
  });
}
