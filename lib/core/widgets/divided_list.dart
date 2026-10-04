import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'section_card.dart';

class DividedList extends StatelessWidget {
  final Widget? header;
  final List<Widget> children;

  const DividedList({super.key, this.header, required this.children});

  @override
  Widget build(BuildContext context) {
    final top = header;
    return SectionCard(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s14,
        vertical: AppSpacing.s4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (top != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: AppSpacing.s10),
              child: top,
            ),
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const Divider(),
            child,
          ],
        ],
      ),
    );
  }
}
