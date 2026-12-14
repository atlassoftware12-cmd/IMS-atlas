import 'package:atlasims/core/licence/licence_service.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/update/update_platform.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Downloads and installs the newest AtlasIMS from inside the app.
Future<void> showUpdateDialog(BuildContext context, Licence licence) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UpdateDialog(licence: licence),
  );
}

enum _Step { ready, downloading, installing, failed }

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.licence});
  final Licence licence;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  _Step _step = _Step.ready;
  double? _progress;
  String _error = '';
  CancelToken? _cancel;

  String get _latest => widget.licence.latestVersion ?? '';

  bool get _isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _isMac => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  Future<void> _start() async {
    final asset = updateAssetName();
    if (asset == null) {
      await _openInBrowser();
      return;
    }
    if (kIsWeb) {
      setState(() => _step = _Step.installing);
      await launchUpdate('');
      return;
    }
    setState(() {
      _step = _Step.downloading;
      _progress = null;
    });
    try {
      final path = await updateDownloadPath(asset);
      _cancel = CancelToken();
      await Dio().download(
        '${widget.licence.downloadBase}$asset',
        path,
        cancelToken: _cancel,
        onReceiveProgress: (got, total) {
          if (!mounted) return;
          setState(() => _progress = total > 0 ? got / total : null);
        },
      );
      if (!mounted) return;
      setState(() => _step = _Step.installing);
      final ok = await launchUpdate(path);
      if (!ok && mounted) {
        setState(() {
          _step = _Step.failed;
          _error = "The installer didn't open.";
        });
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) || !mounted) return;
      setState(() {
        _step = _Step.failed;
        _error =
            "Couldn't download the update. Check your internet "
            'connection and try again.';
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _step = _Step.failed;
        _error = "Couldn't install the update automatically.";
      });
    }
  }

  Future<void> _openInBrowser() async {
    final url = widget.licence.updateUrl;
    if (url != null && url.isNotEmpty) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
    if (mounted) Navigator.of(context).pop();
  }

  String get _installNote {
    if (_isWindows) {
      return 'AtlasIMS will close, update and open again by itself. '
          'If Windows asks for permission, click Yes.';
    }
    if (_isAndroid) {
      return 'Tap Install on the next screen. If asked, allow AtlasIMS to '
          'install apps, then come back and tap Install.';
    }
    if (_isMac) {
      return 'In the window that opens, drag AtlasIMS onto Applications '
          'and choose Replace. Then open AtlasIMS again.';
    }
    return 'Loading the new version…';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final note = widget.licence.updateNote ?? '';

    final body = switch (_step) {
      _Step.ready => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'You have ${AppConstants.appVersion}. Version $_latest is '
            'ready${note.isEmpty ? '.' : ': $note'}',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          Text(
            'Your products, stock and sales are kept.',
            style: theme.textTheme.bodySmall?.copyWith(color: p.positive),
          ),
        ],
      ),
      _Step.downloading => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Downloading…', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: _progress, minHeight: 6),
          const SizedBox(height: 6),
          Text(
            _progress == null ? '' : '${(_progress! * 100).round()}%',
            style: AppTypography.tabular(theme.textTheme.labelMedium),
          ),
        ],
      ),
      _Step.installing => Text(_installNote, style: theme.textTheme.bodyMedium),
      _Step.failed => Text(_error, style: theme.textTheme.bodyMedium),
    };

    return AlertDialog(
      title: Text(
        _step == _Step.failed ? 'Update not finished' : 'Update AtlasIMS',
      ),
      content: SizedBox(width: 380, child: body),
      actions: switch (_step) {
        _Step.ready => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
          FilledButton(onPressed: _start, child: const Text('Update now')),
        ],
        _Step.downloading => [
          TextButton(
            onPressed: () {
              _cancel?.cancel();
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
        ],
        _Step.installing => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
        _Step.failed => [
          TextButton(
            onPressed: _openInBrowser,
            child: const Text('Download from website'),
          ),
          FilledButton(onPressed: _start, child: const Text('Try again')),
        ],
      },
    );
  }
}
