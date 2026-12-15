import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/licence/licence_service.dart';
import 'package:atlasims/core/update/updates_card.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/validators.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:atlasims/features/settings/bloc/settings_event.dart';
import 'package:atlasims/features/settings/bloc/settings_state.dart';
import 'package:atlasims/core/theme/app_theme.dart';
import 'package:atlasims/core/widgets/ui.dart';
import 'package:atlasims/core/backup/backup_card.dart';
import 'package:atlasims/core/demo/shop_tools_cards.dart';
import 'package:atlasims/core/help/help_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Application & store configuration page.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _storeNameController = TextEditingController();
  final _storeAddressController = TextEditingController();
  final _storePhoneController = TextEditingController();
  final _currencyController = TextEditingController();
  final _taxPercentController = TextEditingController();
  bool _allowNegativeStock = false;
  bool _hydrated = false;

  @override
  void dispose() {
    _storeNameController.dispose();
    _storeAddressController.dispose();
    _storePhoneController.dispose();
    _currencyController.dispose();
    _taxPercentController.dispose();
    super.dispose();
  }

  void _hydrateFields(SettingsState state) {
    final settings = state.settings;
    if (settings == null || _hydrated) return;
    _storeNameController.text = settings.storeName;
    _storeAddressController.text = settings.storeAddress ?? '';
    _storePhoneController.text = settings.storePhone ?? '';
    _currencyController.text = settings.currencySymbol;
    _taxPercentController.text = (settings.defaultTaxRateBps / 100)
        .toStringAsFixed(2);
    _allowNegativeStock = settings.allowNegativeStock;
    _hydrated = true;
  }

  void _save(SettingsState state) {
    final current = state.settings;
    if (current == null || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final taxPercent = double.tryParse(_taxPercentController.text.trim()) ?? 0;
    final taxBps = (taxPercent * 100).round().clamp(0, 10000);

    context.read<SettingsBloc>().add(
      SaveSettingsEvent(
        current.copyWith(
          storeName: _storeNameController.text.trim(),
          storeAddress: _storeAddressController.text.trim().isEmpty
              ? null
              : _storeAddressController.text.trim(),
          storePhone: _storePhoneController.text.trim().isEmpty
              ? null
              : _storePhoneController.text.trim(),
          currencySymbol: _currencyController.text.trim(),
          defaultTaxRateBps: taxBps,
          allowNegativeStock: _allowNegativeStock,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ModuleAppBar(
        title: 'Settings',
        subtitle: 'Store details, billing defaults and appearance',
      ),
      body: BlocConsumer<SettingsBloc, SettingsState>(
        listener: (context, state) {
          if (state.status == SettingsStatus.saved) {
            context.showSuccessSnackBar('Settings saved successfully.');
          } else if (state.status == SettingsStatus.error &&
              state.errorMessage != null) {
            context.showErrorSnackBar(state.errorMessage!);
          }
        },
        builder: (context, state) {
          if (state.status == SettingsStatus.loading &&
              state.settings == null) {
            return const LoadingWidget(message: 'Loading settings...');
          }
          if (state.status == SettingsStatus.error && state.settings == null) {
            return ErrorStateWidget(
              message: state.errorMessage ?? 'Unable to load settings.',
              onRetry: () =>
                  context.read<SettingsBloc>().add(const LoadSettingsEvent()),
            );
          }

          _hydrateFields(state);

          final saving = state.status == SettingsStatus.saving;
          InputDecoration field(String label, {String? hint, String? helper}) =>
              InputDecoration(
                labelText: label,
                hintText: hint,
                helperText: helper,
              );
          const gap = SizedBox(height: AppSpace.md);

          return ListView(
            padding: pagePadding(context),
            children: [
              PageBody(
                maxWidth: AppSpace.formMaxWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    UpdatesCard(service: sl<LicenceService>()),
                    const SizedBox(height: AppSpace.lg),
                    const SampleDataCard(),
                    const BackupCard(),
                    const SizedBox(height: AppSpace.lg),
                    const ReceiptPrinterCard(),
                    const SizedBox(height: AppSpace.lg),
                    const HelpCard(),
                    const SizedBox(height: AppSpace.lg),
                    SectionCard(
                      title: 'Appearance',
                      subtitle: 'How AtlasIMS looks on this device',
                      icon: Icons.palette_rounded,
                      iconColor: Theme.of(context).colorScheme.primary,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('System'),
                              icon: Icon(Icons.contrast_rounded, size: 16),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Light'),
                              icon: Icon(Icons.light_mode_outlined, size: 16),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Dark'),
                              icon: Icon(Icons.dark_mode_outlined, size: 16),
                            ),
                          ],
                          selected: {state.themeMode},
                          onSelectionChanged: (selection) {
                            context.read<SettingsBloc>().add(
                              ChangeThemeModeEvent(selection.first),
                            );
                          },
                        ),
                      ),
                    ),
                    if (state.settings != null) ...[
                      const SizedBox(height: AppSpace.lg),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SectionCard(
                              title: 'Store details',
                              subtitle: 'Printed at the top of every invoice',
                              icon: Icons.storefront_rounded,
                              iconColor: Theme.of(context).colorScheme.primary,
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: _storeNameController,
                                    decoration: field(
                                      'Store name',
                                      hint: 'ATLAS STORE',
                                    ),
                                    validator: (v) => Validators.requiredField(
                                      v,
                                      fieldName: 'Store name',
                                    ),
                                  ),
                                  gap,
                                  TextFormField(
                                    controller: _storeAddressController,
                                    decoration: field('Address (optional)'),
                                  ),
                                  gap,
                                  TextFormField(
                                    controller: _storePhoneController,
                                    keyboardType: TextInputType.phone,
                                    decoration: field('Phone (optional)'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpace.lg),
                            SectionCard(
                              title: 'Billing',
                              subtitle: 'Defaults for Point of Sale',
                              icon: Icons.receipt_rounded,
                              iconColor: Theme.of(context).colorScheme.primary,
                              child: Column(
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: _currencyController,
                                          decoration: field('Currency symbol'),
                                          validator: (v) =>
                                              Validators.requiredField(
                                                v,
                                                fieldName: 'Currency symbol',
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpace.md),
                                      Expanded(
                                        child: TextFormField(
                                          controller: _taxPercentController,
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          decoration: field(
                                            'Default tax (%)',
                                            helper: '13 for VAT, 0 for none',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpace.sm),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text(
                                      'Allow selling more than in stock',
                                    ),
                                    subtitle: const Text(
                                      'Stock can go below zero. Leave off to '
                                      'block sales of items you do not have.',
                                    ),
                                    value: _allowNegativeStock,
                                    onChanged: (value) => setState(
                                      () => _allowNegativeStock = value,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpace.xl),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                onPressed: saving ? null : () => _save(state),
                                child: Text(
                                  saving ? 'Saving...' : 'Save settings',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpace.xxl),
                    Text(
                      '${AppConstants.appFullName} · v1.0.0\n'
                      'Made by ${AppConstants.developerName}',
                      textAlign: TextAlign.center,
                      style: context.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
