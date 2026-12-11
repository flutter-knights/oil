import '../../core/di/dependency_injection.dart';
import 'view_model/reminders_cubit.dart';

void initReminders() {
  sl.registerLazySingleton(
    () => RemindersCubit(repository: sl())..start(),
    dispose: (cubit) => cubit.close(),
  );
}
