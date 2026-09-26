import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'card_container.dart';

class DividedList extends StatelessWidget {
  final List<Widget> children;

  const DividedList({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return CardContainer(
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.s14,
          vertical: AppSpacing.s4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const Divider(),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
