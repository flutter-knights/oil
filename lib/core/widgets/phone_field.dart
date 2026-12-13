import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import '../utils/digits_input_formatter.dart';
import 'contact_phone_button.dart';
import 'custom_text_input.dart';

class PhoneField extends StatelessWidget {
  final TextEditingController controller;
  final Future<String?> Function() pick;
  final String? label;
  final String? warning;

  const PhoneField({
    super.key,
    required this.controller,
    required this.pick,
    this.label,
    this.warning,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final input = CustomTextInput(
      label: label ?? l10n.newSalePhone,
      controller: controller,
      isOptional: true,
      hint: l10n.newSalePhoneHint,
      keyboardType: TextInputType.phone,
      textDirection: TextDirection.ltr,
      inputFormatters: [DigitsInputFormatter.asciiDigits],
      suffix: ContactPhoneButton(controller: controller, pick: pick),
    );
    final text = warning;
    if (text == null) return input;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        input,
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) => value.text.trim().isEmpty
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: AppSpacing.s12,
                  ),
                  child: Text(
                    text,
                    style: TS.regular12.copyWith(
                      color: AppTone.warning.colors.color,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
