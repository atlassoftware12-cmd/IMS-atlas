import 'package:atlasims/core/extension/context_extension.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/utils/validators.dart';
import 'package:atlasims/core/widgets/error_state_widget.dart';
import 'package:atlasims/core/widgets/loading_widget.dart';
import 'package:atlasims/core/widgets/module_app_bar.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:atlasims/features/settings/bloc/settings_event.dart';
import 'package:atlasims/features/settings/bloc/settings_state.dart';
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
    _taxPercentController.text = (settings.defaultTaxRateBps / 100).toStringAsFixed(2);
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
      appBar: const ModuleAppBar(title: 'Settings'),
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
          if (state.status == SettingsStatus.loading && state.settings == null) {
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

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Appearance',
                        style: context.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                            icon: Icon(Icons.brightness_auto_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                            icon: Icon(Icons.light_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                            icon: Icon(Icons.dark_mode_outlined),
                          ),
                        ],
                        selected: {state.themeMode},
                        onSelectionChanged: (selection) {
                          context
                              .read<SettingsBloc>()
                              .add(ChangeThemeModeEvent(selection.first));
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (state.settings != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Store & POS Configuration',
                            style: context.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _storeNameController,
                            decoration: const InputDecoration(
                              labelText: 'Store Name',
                              hintText: 'ATLAS STORE',
                            ),
                            validator: (v) => Validators.requiredField(
                              v,
                              fieldName: 'Store Name',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _storeAddressController,
                            decoration: const InputDecoration(
                              labelText: 'Store Address (optional)',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _storePhoneController,
                            decoration: const InputDecoration(
                              labelText: 'Store Phone (optional)',
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _currencyController,
                                  decoration: const InputDecoration(
                                    labelText: 'Currency Symbol',
                                  ),
                                  validator: (v) => Validators.requiredField(
                                    v,
                                    fieldName: 'Currency Symbol',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _taxPercentController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Default Tax (%)',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Allow Billing Above Available Stock'),
                            subtitle: const Text(
                              'Keep disabled to enforce strict stock checks during POS checkout.',
                            ),
                            value: _allowNegativeStock,
                            onChanged: (value) {
                              setState(() {
                                _allowNegativeStock = value;
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: state.status == SettingsStatus.saving
                                  ? null
                                  : () => _save(state),
                              icon: const Icon(Icons.save_outlined),
                              label: Text(
                                state.status == SettingsStatus.saving
                                    ? 'Saving...'
                                    : 'Save Configuration',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text(AppConstants.appFullName),
                  subtitle: const Text(
                    'Developed by ${AppConstants.developerName} • v1.0.0',
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
