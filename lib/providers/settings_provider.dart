import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage_service.dart';

class Settings {
  final bool soundEnabled;
  final bool hapticEnabled;

  const Settings({
    this.soundEnabled = true,
    this.hapticEnabled = true,
  });

  Settings copyWith({bool? soundEnabled, bool? hapticEnabled}) => Settings(
        soundEnabled: soundEnabled ?? this.soundEnabled,
        hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      );
}

class SettingsNotifier extends Notifier<Settings> {
  @override
  Settings build() {
    final store = StorageService.instanceOrNull;
    if (store == null) return const Settings();
    return Settings(
      soundEnabled: store.loadSoundEnabled(),
      hapticEnabled: store.loadHapticEnabled(),
    );
  }

  Future<void> toggleSound() async {
    final newVal = !state.soundEnabled;
    StorageService.instanceOrNull?.saveSoundEnabled(newVal);
    state = state.copyWith(soundEnabled: newVal);
  }

  Future<void> toggleHaptic() async {
    final newVal = !state.hapticEnabled;
    StorageService.instanceOrNull?.saveHapticEnabled(newVal);
    state = state.copyWith(hapticEnabled: newVal);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);
