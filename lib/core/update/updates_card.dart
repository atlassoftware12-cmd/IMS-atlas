import 'package:atlasims/core/licence/licence_service.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/update/update_dialog.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Settings → "About & updates": version, licence, and the update button.
class UpdatesCard extends StatelessWidget {
  const UpdatesCard({super.key, required this.service});

  final LicenceService service;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final theme = Theme.of(context);
        final p = context.palette;
        final l = service.licence;
        final update = service.updateAvailable && l != null;

        final String licenceLine;
        if (l == null) {
          licenceLine = 'Not registered';
        } else if (service.status == LicenceStatus.blocked) {
          licenceLine = 'Licence paused';
        } else if (l.isTrial) {
          licenceLine = 'Free trial · ${service.daysLeft} days left';
        } else {
          licenceLine =
              'Licensed until ${DateFormat('d MMM yyyy').format(l.expiresAt)}';
        }

        final String checkLine;
        if (service.checking) {
          checkLine = 'Checking…';
        } else if (service.lastCheckFailed) {
          checkLine = "Couldn't check. Connect to the internet and try again.";
        } else if (update) {
          checkLine = 'A new version is ready to install.';
        } else if (service.lastChecked != null) {
          checkLine = "You're up to date.";
        } else {
          checkLine = 'Checks automatically each time AtlasIMS opens.';
        }

        return SectionCard(
          title: 'About & updates',
          subtitle: 'Version, licence and new releases',
          icon: Icons.system_update_alt,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Line(
                label: 'Version',
                value: AppConstants.appVersion,
                mono: true,
              ),
              _Line(label: 'Licence', value: licenceLine),
              if (l != null) _Line(label: 'Account', value: l.email),
              const SizedBox(height: AppSpace.md),
              if (update)
                // Deep green strip with the new version in gold.
                Container(
                  color: AppColors.green,
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.new_releases_outlined,
                        color: AppColors.gold,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Version ${l.latestVersion} is available',
                              style: AppTypography.tabular(
                                theme.textTheme.titleSmall,
                              ).copyWith(color: AppColors.gold),
                            ),
                            if ((l.updateNote ?? '').isNotEmpty)
                              Text(
                                l.updateNote!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.sidebarText,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: AppColors.green,
                        ),
                        onPressed: () => showUpdateDialog(context, l),
                        child: const Text('Update now'),
                      ),
                    ],
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        checkLine,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: service.lastCheckFailed
                              ? p.danger
                              : p.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: service.checking || !service.enabled
                          ? null
                          : service.refresh,
                      icon: service.checking
                          ? const SizedBox.square(
                              dimension: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh, size: 16),
                      label: const Text('Check for updates'),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.mono = false});

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(
      color: context.palette.textPrimary,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label.toUpperCase(),
              style: AppTypography.overline(context.palette.textTertiary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: mono ? AppTypography.tabular(style) : style,
            ),
          ),
        ],
      ),
    );
  }
}
