import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../constants/locale_info.dart';
import 'custom_icon_button.dart';

class ContactPhoneButton extends StatelessWidget {
  final TextEditingController controller;
  final Future<String?> Function() pick;

  const ContactPhoneButton({
    super.key,
    required this.controller,
    required this.pick,
  });

  @override
  Widget build(BuildContext context) {
    return CustomIconButton(
      icon: AppIcons.contact,
      tooltip: context.l10n.pickContact,
      style: CustomIconButtonStyle.plain,
      onTap: () async {
        final phone = await pick();
        if (phone == null || !context.mounted) return;
        controller.value = TextEditingValue(
          text: phone,
          selection: TextSelection.collapsed(offset: phone.length),
        );
      },
    );
  }
}
