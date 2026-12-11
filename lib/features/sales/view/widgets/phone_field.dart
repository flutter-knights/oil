import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/presentation/utils/contact_picking.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/widgets/contact_phone_button.dart';
import '../../../../core/widgets/custom_text_input.dart';

class PhoneField extends StatelessWidget {
  final TextEditingController controller;
  final PhonePick pick;
  final String warning;

  const PhoneField({
    super.key,
    required this.controller,
    required this.pick,
    required this.warning,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomTextInput(
          label: l10n.newSalePhone,
          controller: controller,
          isOptional: true,
          hint: l10n.newSalePhoneHint,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          inputFormatters: [DigitsInputFormatter.asciiDigits],
          suffix: ContactPhoneButton(controller: controller, pick: pick),
        ),
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) => value.text.trim().isEmpty
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: AppSpacing.s12,
                  ),
                  child: Text(
                    warning,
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
