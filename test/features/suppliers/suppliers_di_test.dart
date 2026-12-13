import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/suppliers/data/suppliers_local_data_source.dart';
import 'package:oil/features/suppliers/data/suppliers_repository.dart';
import 'package:oil/features/suppliers/view_model/new_supplier_cubit.dart';
import 'package:oil/features/suppliers/view_model/supplier_cubit.dart';
import 'package:oil/features/suppliers/view_model/supplier_invoice_cubit.dart';
import 'package:oil/features/suppliers/view_model/supplier_payment_cubit.dart';
import 'package:oil/features/suppliers/view_model/suppliers_cubit.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_invoice_cubit.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_payment_cubit.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one suppliers repository and data source share the app database', () {
    expect(sl<SuppliersRepository>(), same(sl<SuppliersRepository>()));
    expect(
      sl<SuppliersRepository>().local,
      same(sl<SuppliersLocalDataSource>()),
    );
    expect(sl<SuppliersLocalDataSource>().db, same(sl<AppDatabase>()));
  });

  test(
    'each screen gets its own SuppliersCubit and SupplierCubit on the shared repository',
    () {
      final lists = [sl<SuppliersCubit>(), sl<SuppliersCubit>()];
      final pages = [sl<SupplierCubit>(), sl<SupplierCubit>()];
      for (final cubit in [...lists, ...pages]) {
        addTearDown(cubit.close);
      }

      expect(lists.first, isNot(same(lists.last)));
      expect(pages.first, isNot(same(pages.last)));
      expect(lists.first.repository, same(sl<SuppliersRepository>()));
      expect(pages.first.repository, same(sl<SuppliersRepository>()));
    },
  );

  test('every sheet gets its own Cubit on the shared repository', () {
    void expectOwn<T extends Cubit<Object?>>(
      SuppliersRepository Function(T cubit) repositoryOf,
    ) {
      final first = sl<T>();
      final second = sl<T>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(repositoryOf(first), same(sl<SuppliersRepository>()));
    }

    expectOwn<NewSupplierCubit>((cubit) => cubit.repository);
    expectOwn<SupplierInvoiceCubit>((cubit) => cubit.repository);
    expectOwn<SupplierPaymentCubit>((cubit) => cubit.repository);
    expectOwn<VoidSupplierInvoiceCubit>((cubit) => cubit.repository);
    expectOwn<VoidSupplierPaymentCubit>((cubit) => cubit.repository);
  });
}
