import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/sales/data/sales_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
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
      expect(first.salesRepository, same(sl<SalesRepository>()));
      expect(first.productsRepository, same(sl<ProductsRepository>()));
      expect(first.debtsRepository, same(sl<DebtsRepository>()));
    },
  );
}
