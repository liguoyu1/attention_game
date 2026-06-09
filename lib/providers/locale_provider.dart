import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage_service.dart';

const _localeKey = 'app_locale';
const _defaultLocale = 'en';

/// Supported languages for the language picker.
class LanguageOption {
  final String code;
  final String label;
  const LanguageOption(this.code, this.label);
}

const languageOptions = [
  LanguageOption('en', 'English'),
  LanguageOption('zh', '中文'),
  LanguageOption('ja', '日本語'),
  LanguageOption('ko', '한국어'),
];

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale(_defaultLocale)) {
    _load();
  }

  void _load() {
    final stored = StorageService.instanceOrNull?.getSetting(_localeKey);
    if (stored != null && stored.isNotEmpty) {
      state = Locale(stored);
    }
    // otherwise keep default 'en'
  }

  void setLocale(String code) {
    state = Locale(code);
    StorageService.instanceOrNull?.saveSetting(_localeKey, code);
  }
}

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>(
  (ref) => LocaleNotifier(),
);
