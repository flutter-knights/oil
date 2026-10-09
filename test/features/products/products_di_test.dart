import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/view_model/new_product_cubit.dart';
import 'package:oil/features/settings/data/settings_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('the products repository is one shared instance', () {
    expect(sl<ProductsRepository>(), same(sl<ProductsRepository>()));
  });

  test(
    'every new product gets its own NewProductCubit on the shared repositories',
    () {
      final first = sl<NewProductCubit>();
      final second = sl<NewProductCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<ProductsRepository>()));
      expect(first.settingsRepository, same(sl<SettingsRepository>()));
    },
  );
}
