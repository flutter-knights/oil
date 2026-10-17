import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../constants/locale_info.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/custom_elevated_button.dart';
import '../../widgets/custom_empty_view.dart';
import '../../widgets/custom_icon_button.dart';
import '../../widgets/scrollable_center.dart';

typedef BarcodeScan = Future<String?> Function(BuildContext context);

Future<String?> scanBarcode(BuildContext context) => showDialog<String>(
  context: context,
  useSafeArea: false,
  builder: (_) => const Dialog.fullscreen(child: _BarcodeScanner()),
);

const _linear = [
  BarcodeFormat.ean13,
  BarcodeFormat.ean8,
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
  BarcodeFormat.code128,
  BarcodeFormat.code39,
  BarcodeFormat.code93,
  BarcodeFormat.codabar,
  BarcodeFormat.itf14,
];

class _BarcodeScanner extends StatefulWidget {
  const _BarcodeScanner();

  @override
  State<_BarcodeScanner> createState() => _BarcodeScannerState();
}

class _BarcodeScannerState extends State<_BarcodeScanner> {
  final _controller = MobileScannerController(formats: _linear);
  var _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _detected(BarcodeCapture capture) {
    if (_done || !mounted || ModalRoute.isCurrentOf(context) != true) return;
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue?.trim() ?? '';
      if (code.isEmpty) continue;
      _done = true;
      Navigator.of(context).pop(code);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppScaffold(
      title: l10n.scanBarcode,
      subtitle: l10n.scanHint,
      actions: [
        ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, state, _) => switch (state.torchState) {
            TorchState.unavailable => const SizedBox.shrink(),
            TorchState.on => CustomIconButton(
              icon: AppIcons.torchOff,
              tooltip: l10n.torchOff,
              style: CustomIconButtonStyle.outlined,
              onTap: _controller.toggleTorch,
            ),
            TorchState.off || TorchState.auto => CustomIconButton(
              icon: AppIcons.torch,
              tooltip: l10n.torchOn,
              style: CustomIconButtonStyle.outlined,
              onTap: _controller.toggleTorch,
            ),
          },
        ),
      ],
      body: MobileScanner(
        controller: _controller,
        onDetect: _detected,
        placeholderBuilder: (_) =>
            const Center(child: CircularProgressIndicator()),
        errorBuilder: (context, error) {
          final denied =
              error.errorCode == MobileScannerErrorCode.permissionDenied;
          return ScrollableCenter(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s16,
            ),
            child: CustomEmptyView(
              icon: AppIcons.cameraOff,
              title: denied ? l10n.cameraDenied : l10n.cameraUnavailable,
              message: denied ? l10n.cameraDeniedBody : null,
              action: CustomElevatedButton(
                variant: ButtonVariant.tonal,
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.scanTypeInstead),
              ),
            ),
          );
        },
      ),
    );
  }
}
