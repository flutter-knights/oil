import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import 'custom_badge.dart';

class CustomTextInput extends StatelessWidget {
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
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final l10n = context.l10n;
    final start = prefix;
    final end = suffix;
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          Semantics(
            label: isRequired ? '$label, ${l10n.fieldRequired}' : label,
            excludeSemantics: true,
            child: Row(
              spacing: AppSpacing.s4,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: TS.medium12.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                if (isRequired)
                  Text(
                    '*',
                    style: TS.medium12.copyWith(
                      color: AppTone.danger.colors.color,
                    ),
                  ),
                if (isOptional)
                  CustomBadge(text: l10n.optional, tone: AppTone.neutral),
              ],
            ),
          ),
          TextFormField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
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
            maxLines: obscureText ? 1 : maxLines,
            minLines: obscureText ? null : minLines,
            inputFormatters: inputFormatters,
            validator: validator,
            onChanged: onChanged,
            onFieldSubmitted: onSubmitted,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            style: TS.medium14.copyWith(color: scheme.onSurface),
            decoration: InputDecoration(
              hintText: hint,
              helperText: helper,
              errorText: errorText,
              prefixIcon: start == null ? null : _Adornment(child: start),
              suffixIcon: end == null ? null : _Adornment(child: end),
            ),
          ),
        ],
      ),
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
