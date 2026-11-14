import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../utils/digits_input_formatter.dart';
import '../utils/search_text.dart';
import 'custom_text_input.dart';

class AppAutocompleteField<T extends Object> extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final FutureOr<Iterable<T>> Function(String query) optionsBuilder;
  final String Function(T option) displayString;
  final ValueChanged<T> onSelected;
  final ValueChanged<String>? onSubmitted;
  final bool isRequired;
  final bool isOptional;
  final String? hint;
  final String? helper;
  final String? errorText;
  final Widget? prefix;
  final Widget? suffix;
  final FocusNode? focusNode;

  const AppAutocompleteField({
    super.key,
    required this.label,
    required this.controller,
    required this.optionsBuilder,
    required this.displayString,
    required this.onSelected,
    this.onSubmitted,
    this.isRequired = false,
    this.isOptional = false,
    this.hint,
    this.helper,
    this.errorText,
    this.prefix,
    this.suffix,
    this.focusNode,
  });

  static bool matches(String option, String query) =>
      SearchText.fold(option).contains(SearchText.fold(query));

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
        isOptional: widget.isOptional,
        hint: widget.hint,
        helper: widget.helper,
        errorText: widget.errorText,
        prefix: widget.prefix,
        suffix: widget.suffix,
        onSubmitted: widget.onSubmitted,
        inputFormatters: [DigitsInputFormatter.asciiDigits],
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
    final items = options.toList();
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
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final option = items[index];
                return MergeSemantics(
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
                          borderRadius: BorderRadius.circular(AppRadii.segment),
                        ),
                        child: Text(
                          displayString(option),
                          style: TS.regular13.copyWith(color: scheme.onSurface),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
