import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/profits/model/profit_period.dart';
import 'package:oil/features/profits/view_model/profits_cubit.dart';
import 'package:oil/features/sales/data/sales_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test(
    'every profits screen gets its own ProfitsCubit on the shared sales repository',
    () {
      final first = sl<ProfitsCubit>();
      final second = sl<ProfitsCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<SalesRepository>()));
      expect(first.state.period, ProfitPeriod.day);
    },
  );
}
