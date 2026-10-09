import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/home/view_model/home_cubit.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/sales/data/sales_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('every home tab gets its own HomeCubit on the shared repositories', () {
    final first = sl<HomeCubit>();
    final second = sl<HomeCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
    expect(first.productsRepository, same(sl<ProductsRepository>()));
    expect(first.debtsRepository, same(sl<DebtsRepository>()));
    expect(first.salesRepository, same(sl<SalesRepository>()));
  });
}
