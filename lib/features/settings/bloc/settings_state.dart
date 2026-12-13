import 'package:atlasims/core/models/app_settings_model.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

enum SettingsStatus { initial, loading, loaded, saving, saved, error }

class SettingsState extends Equatable {
  const SettingsState({
    this.status = SettingsStatus.initial,
    this.themeMode = ThemeMode.system,
    this.settings,
    this.errorMessage,
  });

  final SettingsStatus status;
  final ThemeMode themeMode;
  final AppSettingsModel? settings;
  final String? errorMessage;

  SettingsState copyWith({
    SettingsStatus? status,
    ThemeMode? themeMode,
    AppSettingsModel? settings,
    String? errorMessage,
  }) {
    return SettingsState(
      status: status ?? this.status,
      themeMode: themeMode ?? this.themeMode,
      settings: settings ?? this.settings,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, themeMode, settings, errorMessage];
}
