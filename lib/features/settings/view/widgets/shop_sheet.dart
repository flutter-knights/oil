import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/contact_picking.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/contact_phone_button.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/shop_settings.dart';
import '../../view_model/shop_cubit.dart';
import '../../view_model/shop_state.dart';

Future<bool?> showShopSheet(
  BuildContext context, {
  required ShopSettings settings,
  PhonePick pickPhone = pickContactPhone,
}) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<ShopCubit>()..start(settings),
      child: _ShopSheet(pickPhone: pickPhone),
    ),
  );
}

class _ShopSheet extends StatefulWidget {
  final PhonePick pickPhone;

  const _ShopSheet({required this.pickPhone});

  @override
  State<_ShopSheet> createState() => _ShopSheetState();
}

class _ShopSheetState extends State<_ShopSheet> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ShopCubit>();
    _name = TextEditingController(text: cubit.state.name)
      ..addListener(() => cubit.nameChanged(_name.text));
    _phone = TextEditingController(text: cubit.state.phone)
      ..addListener(() => cubit.phoneChanged(_phone.text));
    _address = TextEditingController(text: cubit.state.address)
      ..addListener(() => cubit.addressChanged(_address.text));
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ShopCubit>();
    return BlocListener<ShopCubit, ShopState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case ShopStatus.saved:
            Navigator.of(context).pop(true);
          case ShopStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case ShopStatus.editing || ShopStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<ShopCubit, ShopState>(
        buildWhen: (previous, current) =>
            previous.error != current.error ||
            previous.isBusy != current.isBusy,
        builder: (context, state) => AppBottomSheet(
          title: l10n.settingsShop,
          footer: FormFooter(
            decorated: false,
            onPrimary: cubit.submit,
            primaryLabel: l10n.save,
            isLoading: state.isBusy,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s12,
            children: [
              CustomTextInput(
                label: l10n.shopName,
                controller: _name,
                isRequired: true,
                errorText: state.error?.localized(l10n),
              ),
              CustomTextInput(
                label: l10n.shopPhone,
                controller: _phone,
                isOptional: true,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                inputFormatters: [DigitsInputFormatter.asciiDigits],
                suffix: ContactPhoneButton(
                  controller: _phone,
                  pick: widget.pickPhone,
                ),
              ),
              CustomTextInput(
                label: l10n.shopAddress,
                controller: _address,
                isOptional: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
