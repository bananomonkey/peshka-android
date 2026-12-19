import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/strings.dart';

const _prefKey = 'app_language';

/// Persisted chosen language code (e.g. 'ru', 'en'). The controller starts
/// with the device locale and, once SharedPreferences resolves, restores the
/// saved choice. Tests run without the plugin and keep the in-memory default.
class LanguageController extends Notifier<String> {
  @override
  String build() {
    _loadStored();
    return AppLanguage.defaultCode;
  }

  Future<void> _loadStored() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved != null && AppLanguage.all.any((l) => l.code == saved)) {
        state = saved;
      }
    } catch (_) {
      // Plugin unavailable (tests) — keep the device default.
    }
  }

  Future<void> setLanguage(String code) async {
    state = code;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, code);
    } catch (_) {
      // Storage unavailable (tests): keep the in-memory choice.
    }
  }

  /// Whether the user has ever chosen a language (null = first run).
  static Future<bool> hasStoredLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_prefKey) != null;
    } catch (_) {
      return true; // Tests: assume onboarding already done.
    }
  }

  static Future<void> storeLanguage(String code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, code);
    } catch (_) {
    }
  }
}

final languageProvider =
    NotifierProvider<LanguageController, String>(LanguageController.new);

/// Current localized strings for the app.
final stringsProvider = Provider<AppStrings>((ref) {
  return AppStrings.forCode(ref.watch(languageProvider));
});

extension AppStringsRef on WidgetRef {
  AppStrings get strings => read(stringsProvider);
}

extension AppStringsContext on BuildContext {
  AppStrings get strings {
    return ProviderScope.containerOf(this).read(stringsProvider);
  }
}
