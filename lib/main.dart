import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/config/hydrated_cubit_config.dart';
import 'app/config/licenses.dart';
import 'core/di/dependency_injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerLicenses();
  await initHydratedCubit();
  await initializeDependencies();
  runApp(const OilApp());
}
