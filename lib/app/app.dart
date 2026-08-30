import 'package:flutter/material.dart';
import 'routes/app_router.dart';

class OilApp extends StatelessWidget {
  const OilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Oil',
      debugShowCheckedModeBanner: false,
      routerConfig: AppRouter.router,
    );
  }
}
