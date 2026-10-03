import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'field_label.dart';

class ChoiceChips<T> extends StatelessWidget {
  final String? label;
  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T> onSelected;

  const ChoiceChips({
    super.key,
    this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final chips = Wrap(
      spacing: AppSpacing.s8,
      children: [
        for (final (value, text) in options)
          ChoiceChip(
            label: Text(text),
            selected: value == selected,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => onSelected(value),
          ),
      ],
    );
    final title = label;
    if (title == null) return chips;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [
        FieldLabel(label: title),
        chips,
      ],
    );
  }
}
