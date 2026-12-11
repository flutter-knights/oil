import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/reminders/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/data/sales_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test(
    'one RemindersCubit on the sales repository, started by its registration',
    () async {
      final cubit = sl<RemindersCubit>();

      expect(cubit, same(sl<RemindersCubit>()));
      expect(cubit.repository, same(sl<SalesRepository>()));
      expect(cubit.state.startedOn, isNotNull);
      await expectLater(
        cubit.stream,
        emitsThrough(predicate<dynamic>((state) => state.reminders != null)),
      );
    },
  );
}
