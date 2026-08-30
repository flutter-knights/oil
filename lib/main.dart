import 'package:flutter/material.dart';
import 'package:oil/di/dependency_injection.dart';
import 'app/app.dart';

void main() {
  initializeDependencies();
  runApp(const OilApp());
}
