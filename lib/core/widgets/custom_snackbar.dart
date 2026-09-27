import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/typography_styles.dart';

abstract final class CustomSnackBar {
  static OverlayEntry? _current;

  static void showSuccess(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) => _show(
    context,
    message: message,
    tone: AppTone.success,
    icon: AppIcons.success,
    duration: duration,
  );

  static void showError(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) => _show(
    context,
    message: message,
    tone: AppTone.danger,
    icon: AppIcons.error,
    duration: duration,
  );

  static void _show(
    BuildContext context, {
    required String message,
    required AppTone tone,
    required IconData icon,
    required Duration duration,
  }) {
    final previous = _current;
    if (previous != null) {
      previous.remove();
      previous.dispose();
    }
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _SnackBar(
        message: message,
        tone: tone,
        icon: icon,
        duration: duration,
        onDismissed: () {
          if (!identical(_current, entry)) return;
          _current = null;
          entry.remove();
          entry.dispose();
        },
      ),
    );
    _current = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
  }
}

class _SnackBar extends StatefulWidget {
  final String message;
  final AppTone tone;
  final IconData icon;
  final Duration duration;
  final VoidCallback onDismissed;

  const _SnackBar({
    required this.message,
    required this.tone,
    required this.icon,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_SnackBar> createState() => _SnackBarState();
}

class _SnackBarState extends State<_SnackBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  )..forward();
  late final Timer _timer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    if (_dismissing) return;
    _dismissing = true;
    _timer.cancel();
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _timer.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      start: AppSpacing.s16,
      end: AppSpacing.s16,
      bottom: AppSpacing.s16 + MediaQuery.viewPaddingOf(context).bottom,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut)),
        child: FadeTransition(
          opacity: _controller,
          child: Semantics(
            container: true,
            liveRegion: true,
            child: Material(
              color: widget.tone.colors.solid,
              elevation: 3,
              borderRadius: BorderRadius.circular(AppRadii.button),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.s16,
                  AppSpacing.s4,
                  AppSpacing.s4,
                  AppSpacing.s4,
                ),
                child: Row(
                  spacing: AppSpacing.s12,
                  children: [
                    Icon(widget.icon, size: 20, color: AppColors.white),
                    Expanded(
                      child: Text(
                        widget.message,
                        style: TS.semi14.copyWith(color: AppColors.white),
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      onPressed: _dismiss,
                      icon: const Icon(
                        AppIcons.close,
                        size: 18,
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
