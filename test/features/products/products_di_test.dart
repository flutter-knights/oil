import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/products/data/products_repository.dart';

void main() {
  setUp(() async {
    await sl.reset();
    await initializeDependencies(
      database: AppDatabase(NativeDatabase.memory()),
    );
  });

  test('the products repository is one shared instance', () {
    expect(sl<ProductsRepository>(), same(sl<ProductsRepository>()));
  });
}
