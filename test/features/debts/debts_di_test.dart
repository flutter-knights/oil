import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/view_model/collection_cubit.dart';
import 'package:oil/features/debts/view_model/debts_cubit.dart';
import 'package:oil/features/debts/view_model/statement_cubit.dart';
import 'package:oil/features/debts/view_model/void_collection_cubit.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one debts repository and data source share the app database', () {
    expect(sl<DebtsRepository>(), same(sl<DebtsRepository>()));
    expect(sl<DebtsRepository>().local, same(sl<DebtsLocalDataSource>()));
    expect(sl<DebtsLocalDataSource>().db, same(sl<AppDatabase>()));
  });

  test('every debts tab gets its own DebtsCubit on the shared repository', () {
    final first = sl<DebtsCubit>();
    final second = sl<DebtsCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
    expect(first.repository, same(sl<DebtsRepository>()));
  });

  test(
    'every statement gets its own StatementCubit on the shared repository',
    () {
      final first = sl<StatementCubit>();
      final second = sl<StatementCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<DebtsRepository>()));
    },
  );

  test(
    'every payment sheet gets its own CollectionCubit on the shared repository',
    () {
      final first = sl<CollectionCubit>();
      final second = sl<CollectionCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<DebtsRepository>()));
    },
  );

  test(
    'every void sheet gets its own VoidCollectionCubit on the shared repository',
    () {
      final first = sl<VoidCollectionCubit>();
      final second = sl<VoidCollectionCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<DebtsRepository>()));
    },
  );
}
