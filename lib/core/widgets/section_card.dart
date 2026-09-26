import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'card_container.dart';

class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(AppSpacing.s14),
  });

  @override
  Widget build(BuildContext context) {
    return CardContainer(
      child: Padding(padding: padding, child: child),
    );
  }
}
