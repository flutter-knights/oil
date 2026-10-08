import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';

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
}
