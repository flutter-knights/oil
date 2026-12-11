import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_state.dart';

export 'sales.dart' show sampleReminder;

class FakeRemindersCubit extends Cubit<RemindersState>
    implements RemindersCubit {
  FakeRemindersCubit(super.initialState);

  final calls = <String>[];

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void watch() => calls.add('watch');

  @override
  void refreshDay() => calls.add('refreshDay');

  void push(RemindersState state) => emit(state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
