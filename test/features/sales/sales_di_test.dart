import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/view_model/expense_cubit.dart';
import 'package:oil/features/sales/view_model/invoice_cubit.dart';
import 'package:oil/features/sales/view_model/new_reminder_cubit.dart';
import 'package:oil/features/sales/view_model/new_sale_cubit.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';
import 'package:oil/features/sales/view_model/reminder_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/view_model/sales_cubit.dart';
import 'package:oil/features/sales/view_model/void_sale_cubit.dart';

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

  test(
    'every expense sheet gets its own ExpenseCubit on the shared repository',
    () {
      final first = sl<ExpenseCubit>();
      final second = sl<ExpenseCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<SalesRepository>()));
    },
  );

  test('every add-item sheet gets its own SaleLineCubit', () {
    final first = sl<SaleLineCubit>();
    final second = sl<SaleLineCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
  });

  test(
    'every new sale gets its own NewSaleCubit on the shared repositories',
    () {
      final first = sl<NewSaleCubit>();
      final second = sl<NewSaleCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<SalesRepository>()));
      expect(first.productsRepository, same(sl<ProductsRepository>()));
    },
  );

  test('every invoice gets its own InvoiceCubit on the shared repository', () {
    final first = sl<InvoiceCubit>();
    final second = sl<InvoiceCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
    expect(first.repository, same(sl<SalesRepository>()));
  });

  test(
    'every void sheet gets its own VoidSaleCubit on the shared repository',
    () {
      final first = sl<VoidSaleCubit>();
      final second = sl<VoidSaleCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<SalesRepository>()));
    },
  );

  test(
    'every reminder sheet gets its own ReminderCubit on the shared repository',
    () {
      final first = sl<ReminderCubit>();
      final second = sl<ReminderCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<SalesRepository>()));
    },
  );

  test(
    'every new reminder gets its own NewReminderCubit on the shared repository',
    () {
      final first = sl<NewReminderCubit>();
      final second = sl<NewReminderCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<SalesRepository>()));
    },
  );

  test(
    'one RemindersCubit on the shared repository, watching from its registration',
    () async {
      final cubit = sl<RemindersCubit>();

      expect(cubit, same(sl<RemindersCubit>()));
      expect(cubit.repository, same(sl<SalesRepository>()));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.all, isEmpty);
    },
  );
}
