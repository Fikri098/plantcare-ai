import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/providers.dart';
import '../../../data/repositories/settings_repository.dart';

class SettingsState {
  const SettingsState({
    required this.themeMode,
    required this.catalogUrl,
    required this.notificationsEnabled,
  });

  final ThemeMode themeMode;
  final String catalogUrl;
  final bool notificationsEnabled;

  SettingsState copyWith({ThemeMode? themeMode, String? catalogUrl, bool? notificationsEnabled}) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      catalogUrl: catalogUrl ?? this.catalogUrl,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }

  static const initial = SettingsState(
    themeMode: ThemeMode.system,
    catalogUrl: '',
    notificationsEnabled: false,
  );
}

class SettingsController extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    _load();
    return SettingsState.initial;
  }

  Future<void> _load() async {
    final repo = ref.read(settingsRepositoryProvider);
    final values = await repo.loadAll();
    final modeName = values[SettingsKeys.themeMode];
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => ThemeMode.system,
    );
    state = state.copyWith(
      themeMode: mode,
      catalogUrl: values[SettingsKeys.catalogUrl] ?? '',
      notificationsEnabled: values[SettingsKeys.notificationsEnabled] == '1',
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(settingsRepositoryProvider).put(SettingsKeys.themeMode, mode.name);
  }

  Future<void> setCatalogUrl(String url) async {
    state = state.copyWith(catalogUrl: url);
    await ref.read(settingsRepositoryProvider).put(SettingsKeys.catalogUrl, url);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    state = state.copyWith(notificationsEnabled: enabled);
    await ref.read(settingsRepositoryProvider).put(SettingsKeys.notificationsEnabled, enabled ? '1' : '0');
  }
}

final settingsControllerProvider = NotifierProvider<SettingsController, SettingsState>(SettingsController.new);
