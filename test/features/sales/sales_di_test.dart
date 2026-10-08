import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/view_model/sales_cubit.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one sales repository and data source share the app database', () {
    expect(sl<SalesRepository>(), same(sl<SalesRepository>()));
    expect(sl<SalesRepository>().local, same(sl<SalesLocalDataSource>()));
    expect(sl<SalesLocalDataSource>().db, same(sl<AppDatabase>()));
  });

  test('every sales tab gets its own SalesCubit on the shared repository', () {
    final first = sl<SalesCubit>();
    final second = sl<SalesCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
    expect(first.repository, same(sl<SalesRepository>()));
  });
}
