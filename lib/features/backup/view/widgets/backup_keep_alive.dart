import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/locale_info.dart';
import '../../view_model/backup_cubit.dart';
import '../../view_model/backup_state.dart';

const _channel = MethodChannel('com.flutterknights.oil/backup');

class BackupKeepAlive extends StatefulWidget {
  final Widget child;

  const BackupKeepAlive({super.key, required this.child});

  @override
  State<BackupKeepAlive> createState() => _BackupKeepAliveState();
}

class _BackupKeepAliveState extends State<BackupKeepAlive> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report(context.read<BackupCubit>().state);
  }

  Future<void> _report(BackupState state) async {
    final l10n = context.l10n;
    try {
      await _channel.invokeMethod('update', {
        'due': state.isDue,
        'uploading': state.isUploading,
        'title': l10n.backupTitle,
        'text': l10n.backupRunning,
      });
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<BackupCubit, BackupState>(
    listenWhen: (previous, current) =>
        previous.isDue != current.isDue ||
        previous.isUploading != current.isUploading,
    listener: (_, state) => _report(state),
    child: widget.child,
  );
}
