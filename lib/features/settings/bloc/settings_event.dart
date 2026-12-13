import 'package:atlasims/core/models/app_settings_model.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

sealed class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

final class LoadSettingsEvent extends SettingsEvent {
  const LoadSettingsEvent();
}

final class ChangeThemeModeEvent extends SettingsEvent {
  const ChangeThemeModeEvent(this.themeMode);

  final ThemeMode themeMode;

  @override
  List<Object?> get props => [themeMode];
}

final class SaveSettingsEvent extends SettingsEvent {
  const SaveSettingsEvent(this.settings);

  final AppSettingsModel settings;

  @override
  List<Object?> get props => [settings];
}
