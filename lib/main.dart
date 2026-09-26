import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/config/hydrated_cubit_config.dart';
import 'core/di/dependency_injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initHydratedCubit();
  await initializeDependencies();
  runApp(const OilApp());
}
