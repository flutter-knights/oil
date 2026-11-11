import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import 'field_label.dart';

class CustomTextInput extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final bool isRequired;
  final bool isOptional;
  final String? hint;
  final String? helper;
  final String? errorText;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int? maxLines;
  final int? minLines;
  final Widget? prefix;
  final Widget? suffix;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscureText;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final TextDirection? textDirection;
  final bool emphasized;

  const CustomTextInput({
    super.key,
    required this.label,
    required this.controller,
    this.isRequired = false,
    this.isOptional = false,
    this.hint,
    this.helper,
    this.errorText,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.prefix,
    this.suffix,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.obscureText = false,
    this.inputFormatters,
    this.textInputAction,
    this.focusNode,
    this.textDirection,
    this.emphasized = false,
  });

  @override
  State<CustomTextInput> createState() => _CustomTextInputState();
}

class _CustomTextInputState extends State<CustomTextInput> {
  FocusNode? _ownFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_caretToEnd);
  }

  @override
  void didUpdateWidget(CustomTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.focusNode ?? _ownFocusNode;
    if (previous == _focusNode) return;
    previous?.removeListener(_caretToEnd);
    _focusNode.addListener(_caretToEnd);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_caretToEnd);
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _caretToEnd() {
    final direction = widget.textDirection;
    if (!mounted ||
        !_focusNode.hasFocus ||
        direction == null ||
        direction == Directionality.of(context)) {
      return;
    }
    final controller = widget.controller;
    if (!controller.selection.isCollapsed) return;
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final CustomTextInput(
      :label,
      :isRequired,
      :isOptional,
      :textDirection,
      :obscureText,
      :emphasized,
    ) = widget;
    final start = widget.prefix;
    final end = widget.suffix;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [
        ExcludeSemantics(
          child: FieldLabel(
            label: label,
            isRequired: isRequired,
            isOptional: isOptional,
          ),
        ),
        Semantics(
          label: FieldLabel.spoken(
            context,
            label,
            isRequired: isRequired,
            isOptional: isOptional,
          ),
          child: TextFormField(
            controller: widget.controller,
            focusNode: _focusNode,
            enabled: widget.enabled,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            textDirection: textDirection,
            textAlign: textDirection == null
                ? TextAlign.start
                : switch (Directionality.of(context)) {
                    TextDirection.rtl => TextAlign.right,
                    TextDirection.ltr => TextAlign.left,
                  },
            obscureText: obscureText,
            autocorrect: !obscureText,
            enableSuggestions: !obscureText,
            maxLines: obscureText ? 1 : widget.maxLines,
            minLines: obscureText ? null : widget.minLines,
            inputFormatters: widget.inputFormatters,
            validator: widget.validator,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onSubmitted,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            style: (emphasized ? TS.bold22 : TS.medium14).copyWith(
              color: scheme.onSurface,
            ),
            decoration: InputDecoration(
              hintText: widget.hint,
              helperText: widget.helper,
              errorText: widget.errorText,
              contentPadding: emphasized
                  ? const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.s12,
                      vertical: AppSpacing.s14,
                    )
                  : null,
              prefixIcon: start == null ? null : _Adornment(child: start),
              suffixIcon: end == null ? null : _Adornment(child: end),
            ),
          ),
        ),
      ],
    );
  }
}

class _Adornment extends StatelessWidget {
  final Widget child;

  const _Adornment({required this.child});

  @override
  Widget build(BuildContext context) {
    final color = context.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s12,
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: 18, color: color),
        child: DefaultTextStyle.merge(
          style: TS.regular12.copyWith(color: color),
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
  }
}
