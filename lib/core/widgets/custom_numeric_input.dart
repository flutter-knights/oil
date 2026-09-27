import 'package:flutter/material.dart';

import '../utils/digits_input_formatter.dart';
import 'custom_text_input.dart';

class CustomNumericInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool isRequired;
  final bool isOptional;
  final String? hint;
  final String? helper;
  final String? errorText;
  final String? Function(String?)? validator;
  final bool allowDecimal;
  final String? prefix;
  final String? suffix;
  final Widget? suffixIcon;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;

  const CustomNumericInput({
    super.key,
    required this.label,
    required this.controller,
    this.isRequired = false,
    this.isOptional = false,
    this.hint,
    this.helper,
    this.errorText,
    this.validator,
    this.allowDecimal = true,
    this.prefix,
    this.suffix,
    this.suffixIcon,
    this.enabled = true,
    this.onChanged,
    this.textInputAction,
  });

  @override
  Widget build(BuildContext context) {
    final start = prefix;
    final end = suffix;
    return CustomTextInput(
      label: label,
      controller: controller,
      isRequired: isRequired,
      isOptional: isOptional,
      hint: hint,
      helper: helper,
      errorText: errorText,
      validator: validator,
      enabled: enabled,
      onChanged: onChanged,
      textInputAction: textInputAction,
      textDirection: TextDirection.ltr,
      textAlign: Directionality.of(context) == TextDirection.rtl
          ? TextAlign.right
          : TextAlign.left,
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      inputFormatters: [DigitsInputFormatter(decimal: allowDecimal)],
      prefix: start == null ? null : Text(start),
      suffix: suffixIcon ?? (end == null ? null : Text(end)),
    );
  }
}
