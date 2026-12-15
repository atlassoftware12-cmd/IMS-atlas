import 'package:atlasims/core/backup/backup_service.dart';
import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/extension/date_extension.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/widgets/app_restarter.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// How many days without a backup before AtlasIMS reminds the shop.
const int kBackupReminderDays = 7;

/// Saves a backup file the shop can keep on Google Drive, a USB stick or
/// another phone, and restores from one.
Future<bool> saveBackupFile(BuildContext context) async {
  final service = sl<BackupService>();
  try {
    final bytes = await service.export();
    final name = BackupService.fileName(DateTime.now());
    final path = await FilePicker.saveFile(
      dialogTitle: 'Save AtlasIMS backup',
      fileName: name,
      bytes: bytes,
    );
    // The web download has no path; a null path elsewhere means cancelled.
    if (path == null && !kIsWeb) return false;
    await service.markBackedUp();
    if (context.mounted) {
      context.showSuccessSnackBar(
        'Backup saved. Keep a copy off this device too, '
        'e.g. Google Drive or a USB stick.',
      );
    }
    return true;
  } catch (e) {
    if (context.mounted) context.showErrorSnackBar('Backup failed: $e');
    return false;
  }
}

class BackupCard extends StatefulWidget {
  const BackupCard({super.key});

  @override
  State<BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<BackupCard> {
  final _service = sl<BackupService>();
  bool _busy = false;

  Future<void> _backup() async {
    setState(() => _busy = true);
    await saveBackupFile(context);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _restore() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Choose an AtlasIMS backup',
      withData: true,
    );
    final bytes = picked?.files.single.bytes;
    if (bytes == null || !mounted) return;

    final BackupSummary summary;
    try {
      summary = _service.inspect(bytes);
    } on BackupException catch (e) {
      context.showErrorSnackBar(e.message);
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Replace all data with this backup?'),
        content: Text(
          [
            if (summary.storeName != null) 'Store: ${summary.storeName}',
            if (summary.createdAt != null)
              'Saved: ${summary.createdAt!.formattedDateTime}',
            '${summary.products} products · ${summary.sales} sales',
            '',
            'Everything currently on this device will be replaced. '
                'Save a backup of it first if you may need it.',
          ].join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Replace data'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.restore(bytes);
      if (!mounted) return;
      context.showSuccessSnackBar('Backup restored.');
      AppRestarter.restart(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showErrorSnackBar(
        e is BackupException ? e.message : 'Restore failed: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final last = _service.lastBackupAt;
    final days = _service.daysSinceBackup;
    final overdue = days == null || days >= kBackupReminderDays;

    return SectionCard(
      title: 'Backup',
      subtitle: 'Your shop data lives only on this device',
      icon: Icons.backup_outlined,
      iconColor: theme.colorScheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            last == null
                ? 'No backup yet. If this device is lost or breaks, '
                    'products and sales cannot be recovered.'
                : 'Last backup: ${last.formattedDateTime}'
                    '${days! > 0 ? ' ($days day${days == 1 ? '' : 's'} ago)' : ''}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: overdue ? p.danger : null,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Save a backup at least once a week and keep it on Google '
            'Drive, a USB stick or another phone. To move to a new device, '
            'restore the file there.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : _backup,
                icon: const Icon(Icons.save_alt_rounded, size: 18),
                label: const Text('Save backup'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _restore,
                icon: const Icon(Icons.restore_rounded, size: 18),
                label: const Text('Restore from backup'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dashboard strip shown when the last backup is a week old or missing.
class BackupReminder extends StatefulWidget {
  const BackupReminder({super.key});

  @override
  State<BackupReminder> createState() => _BackupReminderState();
}

class _BackupReminderState extends State<BackupReminder> {
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    final days = sl<BackupService>().daysSinceBackup;
    if (_hidden || (days != null && days < kBackupReminderDays)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(
          color: p.subtle,
          border: Border(left: BorderSide(color: p.warning, width: 3)),
        ),
        child: Row(
          children: [
            Icon(Icons.backup_outlined, color: p.warning, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                days == null
                    ? 'No backup yet. Save one so your data is safe if this '
                        'device is lost.'
                    : 'Last backup was $days days ago. Save a new one.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            TextButton(
              onPressed: () async {
                final saved = await saveBackupFile(context);
                if (saved && mounted) setState(() => _hidden = true);
              },
              child: const Text('Back up now'),
            ),
          ],
        ),
      ),
    );
  }
}
