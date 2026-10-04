import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';

import 'hydrated_storage_stub.dart';

AppDatabase testDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

Future<void> initTestDependencies() async {
  installHydratedStorageStub();
  await sl.reset();
  await initializeDependencies(database: testDatabase());
}
