import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import '../utils/digits_input_formatter.dart';

class AppSearchBar extends StatefulWidget {
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final Duration debounce;

  const AppSearchBar({
    super.key,
    this.onChanged,
    this.hintText,
    this.debounce = const Duration(milliseconds: 400),
  });

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  final _controller = TextEditingController();
  Timer? _debounce;
  bool _hasText = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String raw) {
    final hasText = raw.isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
    _debounce?.cancel();
    final callback = widget.onChanged;
    if (callback == null) return;
    final value = DigitsInputFormatter.normalizeDigits(raw);
    if (value.isEmpty || widget.debounce == Duration.zero) {
      callback(value);
      return;
    }
    _debounce = Timer(widget.debounce, () {
      if (mounted) callback(value);
    });
  }

  void _clear() {
    _controller.clear();
    _onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: _onChanged,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      textInputAction: TextInputAction.search,
      style: TS.medium14.copyWith(color: context.colorScheme.onSurface),
      decoration: InputDecoration(
        hintText: widget.hintText ?? context.l10n.searchHint,
        prefixIcon: const Icon(AppIcons.search, size: 18),
        suffixIcon: !_hasText
            ? null
            : IconButton(
                tooltip: context.l10n.clear,
                onPressed: _clear,
                icon: const Icon(AppIcons.close, size: 18),
              ),
      ),
    );
  }
}
