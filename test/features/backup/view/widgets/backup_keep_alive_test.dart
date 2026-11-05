import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/backup/view/widgets/backup_keep_alive.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';

import '../../../../support/backup.dart';
import '../../../../support/pump_app.dart';

const _channel = MethodChannel('com.flutterknights.oil/backup');

Map<String, Object> _arabic({bool due = false, bool uploading = false}) => {
  'due': due,
  'uploading': uploading,
  'title': 'النسخ الاحتياطي · Google Drive',
  'text': 'بيتنسخ دلوقتي…',
};

void main() {
  final calls = <MethodCall>[];
  final linked = BackupState(today: DateTime(2026, 10, 31), linked: true);

  void answer() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        return null;
      });

  setUp(() {
    calls.clear();
    answer();
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null),
  );

  Future<void> pump(
    WidgetTester tester,
    FakeBackupCubit backup, {
    Locale locale = AppLocales.arabic,
  }) async {
    await tester.pumpWidget(
      BlocProvider<BackupCubit>.value(
        value: backup,
        child: testApp(
          const BackupKeepAlive(child: Text('child')),
          locale: locale,
        ),
      ),
    );
    await tester.pump();
  }

  FakeBackupCubit cubit(BackupState state) {
    final backup = FakeBackupCubit(state);
    addTearDown(backup.close);
    return backup;
  }

  testWidgets('tells Android where backup stands as soon as it shows', (
    tester,
  ) async {
    await pump(
      tester,
      cubit(linked.copyWith(status: BackupStatus.autoBackingUp)),
    );

    expect(find.text('child'), findsOneWidget);
    expect(calls.map((call) => call.method), ['update']);
    expect(calls.single.arguments, _arabic(uploading: true));
  });

  testWidgets(
    'tells Android when an upload could start, starts or ends, and nothing '
    'else',
    (tester) async {
      final backup = cubit(linked);
      await pump(tester, backup);
      calls.clear();

      for (final state in [
        linked.copyWith(pending: true),
        linked.copyWith(pending: true, health: BackupHealth.failed),
        linked.copyWith(pending: true, status: BackupStatus.choosing),
        linked.copyWith(pending: true, status: BackupStatus.autoBackingUp),
        linked.copyWith(
          pending: true,
          status: BackupStatus.autoBackingUp,
          today: DateTime(2026, 11),
        ),
        linked.copyWith(pending: true),
        linked.copyWith(lastBackupAt: DateTime(2026, 10, 31, 9)),
      ]) {
        backup.push(state);
        await tester.pump();
      }

      expect(calls.map((call) => call.arguments), [
        _arabic(due: true),
        _arabic(),
        _arabic(uploading: true),
        _arabic(due: true),
        _arabic(),
      ]);
    },
  );

  testWidgets('an unlinked install with changes is never due', (tester) async {
    await pump(
      tester,
      cubit(BackupState(today: DateTime(2026, 10, 31), pending: true)),
    );

    expect(calls.single.arguments, _arabic());
  });

  testWidgets('a language switch resends the notice in the new language', (
    tester,
  ) async {
    final backup = cubit(linked);
    await pump(tester, backup);
    calls.clear();

    await pump(tester, backup, locale: AppLocales.english);

    expect(calls.single.arguments, {
      'due': false,
      'uploading': false,
      'title': 'Backup · Google Drive',
      'text': 'Backing up…',
    });
  });

  for (final (why, error) in [
    ('without the Android side', null),
    ('when Android refuses', PlatformException(code: 'refused')),
  ]) {
    testWidgets('$why nothing breaks', (tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            _channel,
            error == null ? null : (call) async => throw error,
          );
      final backup = cubit(linked);
      await pump(tester, backup);

      backup.push(linked.copyWith(status: BackupStatus.autoBackingUp));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('child'), findsOneWidget);
    });
  }
}
