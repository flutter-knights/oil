import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/export/data/export_local_data_source.dart';
import 'package:oil/features/export/data/export_repository.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';
import 'package:oil/features/products/data/products_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one export repository and data source share the app database', () {
    expect(sl<ExportRepository>(), same(sl<ExportRepository>()));
    expect(sl<ExportRepository>().local, same(sl<ExportLocalDataSource>()));
    expect(sl<ExportLocalDataSource>().db, same(sl<AppDatabase>()));
  });

  test(
    'every export card gets its own idle ExportCubit on the shared repositories',
    () {
      final first = sl<ExportCubit>();
      final second = sl<ExportCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.state, const ExportState());
      expect(first.repository, same(sl<ExportRepository>()));
      expect(first.productsRepository, same(sl<ProductsRepository>()));
      expect(first.debtsRepository, same(sl<DebtsRepository>()));
    },
  );
}
