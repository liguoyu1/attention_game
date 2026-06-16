import 'package:flutter/services.dart';
import 'package:flame_audio/flame_audio.dart';
import 'storage_service.dart';

class AudioManager {
  static AudioManager? _instance;
  static AudioManager get instance => _instance!;

  bool _loaded = false;

  AudioManager._();

  static Future<void> init() async {
    _instance = AudioManager._();
    try {
      await FlameAudio.audioCache.loadAll([
        'tap.wav',
        'correct.wav',
        'wrong.wav',
        'combo.wav',
        'level_complete.wav',
        'star.wav',
      ]);
      _instance!._loaded = true;
    } catch (_) {
      _instance!._loaded = false;
    }
  }

  bool get _enabled {
    try {
      return StorageService.instanceOrNull?.loadSoundEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  void playTap() {
    if (!_enabled) return;
    if (_loaded) {
      FlameAudio.play('tap.wav', volume: 0.4);
    } else {
      SystemSound.play(SystemSoundType.click);
    }
  }

  void playCorrect() {
    if (!_enabled) return;
    if (_loaded) FlameAudio.play('correct.wav', volume: 0.5);
    HapticFeedback.lightImpact();
  }

  void playWrong() {
    if (!_enabled) return;
    if (_loaded) FlameAudio.play('wrong.wav', volume: 0.5);
    HapticFeedback.heavyImpact();
  }

  void playCombo() {
    if (!_enabled) return;
    if (_loaded) FlameAudio.play('combo.wav', volume: 0.5);
    HapticFeedback.mediumImpact();
  }

  void playLevelComplete() {
    if (!_enabled) return;
    if (_loaded) FlameAudio.play('level_complete.wav', volume: 0.6);
    HapticFeedback.heavyImpact();
  }

  void playStar() {
    if (!_enabled) return;
    if (_loaded) FlameAudio.play('star.wav', volume: 0.4);
    HapticFeedback.lightImpact();
  }
}
