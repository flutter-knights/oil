import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../utils/digits_input_formatter.dart';
import 'custom_text_input.dart';

final _asciiDigits = TextInputFormatter.withFunction(
  (_, value) =>
      value.copyWith(text: DigitsInputFormatter.normalizeDigits(value.text)),
);

class AppAutocompleteField<T extends Object> extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final FutureOr<Iterable<T>> Function(String query) optionsBuilder;
  final String Function(T option) displayString;
  final ValueChanged<T> onSelected;
  final bool isRequired;
  final String? hint;
  final String? errorText;
  final FocusNode? focusNode;

  const AppAutocompleteField({
    super.key,
    required this.label,
    required this.controller,
    required this.optionsBuilder,
    required this.displayString,
    required this.onSelected,
    this.isRequired = false,
    this.hint,
    this.errorText,
    this.focusNode,
  });

  @override
  State<AppAutocompleteField<T>> createState() =>
      _AppAutocompleteFieldState<T>();
}

class _AppAutocompleteFieldState<T extends Object>
    extends State<AppAutocompleteField<T>> {
  FocusNode? _ownFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void dispose() {
    _ownFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<T>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      displayStringForOption: widget.displayString,
      optionsBuilder: (value) => widget.optionsBuilder(value.text),
      onSelected: widget.onSelected,
      fieldViewBuilder: (context, controller, focusNode, _) => CustomTextInput(
        label: widget.label,
        controller: controller,
        focusNode: focusNode,
        isRequired: widget.isRequired,
        hint: widget.hint,
        errorText: widget.errorText,
        inputFormatters: [_asciiDigits],
      ),
      optionsViewBuilder: (context, onSelected, options) => _Options<T>(
        options: options,
        displayString: widget.displayString,
        onSelected: onSelected,
      ),
    );
  }
}

class _Options<T extends Object> extends StatelessWidget {
  final Iterable<T> options;
  final String Function(T option) displayString;
  final AutocompleteOnSelected<T> onSelected;

  const _Options({
    required this.options,
    required this.displayString,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final highlighted = AutocompleteHighlightedOption.of(context);
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSpacing.s4),
        child: Material(
          color: scheme.surfaceContainer,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.field),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
              children: [
                for (final (index, option) in options.indexed)
                  MergeSemantics(
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        onTap: () => onSelected(option),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          alignment: AlignmentDirectional.centerStart,
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpacing.s8,
                          ),
                          decoration: BoxDecoration(
                            color: index == highlighted
                                ? scheme.primaryContainer
                                : null,
                            borderRadius: BorderRadius.circular(
                              AppRadii.segment,
                            ),
                          ),
                          child: Text(
                            displayString(option),
                            style: TS.regular13.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
