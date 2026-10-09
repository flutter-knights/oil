import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
import 'package:oil/features/debts/data/debts_repository.dart';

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
}
