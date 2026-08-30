import 'package:flutter/material.dart';

/// Placeholder landing screen. Rebuild per `.claude/skills/new-screen` once
/// `core/` and `flutter_bloc` exist.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Oil')),
      body: const Center(child: Text('Oil')),
    );
  }
}
