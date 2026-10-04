import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/products/data/products_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('the products repository is one shared instance', () {
    expect(sl<ProductsRepository>(), same(sl<ProductsRepository>()));
  });
}
