import 'package:atlasims/features/settings/bloc/settings_event.dart';
import 'package:atlasims/features/settings/bloc/settings_state.dart';
import 'package:atlasims/features/settings/repositories/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Manages application theme, store identity, and POS billing preferences.
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({
    required this._settingsRepository,
    ThemeMode initialThemeMode = ThemeMode.system,
  }) : super(SettingsState(themeMode: initialThemeMode)) {
    on<LoadSettingsEvent>(_onLoadSettings);
    on<ChangeThemeModeEvent>(_onChangeThemeMode);
    on<SaveSettingsEvent>(_onSaveSettings);
  }

  final SettingsRepository _settingsRepository;

  Future<void> _onLoadSettings(
    LoadSettingsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(status: SettingsStatus.loading));
    final result = await _settingsRepository.getSettings();
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: SettingsStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (settings) => emit(
        state.copyWith(
          status: SettingsStatus.loaded,
          settings: settings,
          themeMode: _parseThemeMode(settings.themeMode),
        ),
      ),
    );
  }

  Future<void> _onChangeThemeMode(
    ChangeThemeModeEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final result = await _settingsRepository.updateThemeMode(event.themeMode);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: SettingsStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (mode) => emit(
        state.copyWith(
          status: SettingsStatus.loaded,
          themeMode: mode,
          settings: state.settings?.copyWith(themeMode: mode.name),
        ),
      ),
    );
  }

  Future<void> _onSaveSettings(
    SaveSettingsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(status: SettingsStatus.saving));
    final result = await _settingsRepository.updateSettings(event.settings);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: SettingsStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (saved) => emit(
        state.copyWith(
          status: SettingsStatus.saved,
          settings: saved,
          themeMode: _parseThemeMode(saved.themeMode),
        ),
      ),
    );
  }

  static ThemeMode _parseThemeMode(String raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}
