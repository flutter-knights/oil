import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class CustomSegmentedControl<T> extends StatelessWidget {
  final T selected;
  final List<(T, String)> segments;
  final ValueChanged<T> onSegmentChanged;
  final bool compact;
  final bool enabled;

  const CustomSegmentedControl({
    super.key,
    required this.selected,
    required this.segments,
    required this.onSegmentChanged,
    this.compact = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final items = [
      for (final (value, label) in segments)
        _Segment(
          label: label,
          selected: value == selected,
          compact: compact,
          onTap: !enabled || value == selected
              ? null
              : () => onSegmentChanged(value),
        ),
    ];
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Stack(
          children: [
            PositionedDirectional(
              top: AppSpacing.s4,
              bottom: AppSpacing.s4,
              start: 0,
              end: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border.all(color: scheme.outline),
                  borderRadius: BorderRadius.circular(AppRadii.field),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s4,
              ),
              child: Row(
                mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                spacing: AppSpacing.s2,
                children: [
                  for (final item in items)
                    compact ? item : Expanded(child: item),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatefulWidget {
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback? onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  State<_Segment> createState() => _SegmentState();
}

class _SegmentState extends State<_Segment> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final onTap = widget.onTap;
    final selected = widget.selected;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: FocusableActionDetector(
          enabled: onTap != null,
          mouseCursor: onTap == null
              ? MouseCursor.defer
              : SystemMouseCursors.click,
          onShowFocusHighlight: (focused) => setState(() => _focused = focused),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => onTap?.call(),
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: AppSpacing.s8,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                constraints: const BoxConstraints(minHeight: 32),
                alignment: Alignment.center,
                padding: widget.compact
                    ? const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacing.s16,
                      )
                    : null,
                decoration: BoxDecoration(
                  color: selected ? scheme.primary : Colors.transparent,
                  border: _focused
                      ? Border.all(color: scheme.primary, width: 2)
                      : null,
                  borderRadius: BorderRadius.circular(AppRadii.segment),
                ),
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TS.bold13.copyWith(
                    color: selected ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
