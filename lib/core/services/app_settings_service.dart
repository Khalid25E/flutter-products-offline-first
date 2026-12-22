import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class AppSettingsService extends GetxService {
  AppSettingsService({GetStorage? storage})
    : _storage = storage ?? GetStorage(boxName);

  static const String boxName = 'app_settings_box';
  static const String _isDarkModeKey = 'isDarkMode';
  static const String _languageCodeKey = 'languageCode';
  static const String hasSeenOnboardingKey = 'has_seen_onboarding';

  final GetStorage _storage;

  late final RxBool isDarkMode = _readInitialDarkMode().obs;
  late final RxString languageCode = _readInitialLanguageCode().obs;
  late final RxBool hasSeenOnboardingObs = _readInitialOnboarding().obs;

  static Future<void> initStorage() async {
    await GetStorage.init(boxName);
  }

  bool _readInitialDarkMode() {
    final saved = _storage.read<bool>(_isDarkModeKey);
    return saved ?? false;
  }

  String _readInitialLanguageCode() {
    final saved = _storage.read<String>(_languageCodeKey);
    if (saved == 'en' || saved == 'ar') {
      return saved!;
    }
    return 'ar';
  }

  bool _readInitialOnboarding() {
    return _storage.read<bool>(hasSeenOnboardingKey) ?? false;
  }

  bool get hasSeenOnboarding => hasSeenOnboardingObs.value;

  Future<void> setHasSeenOnboarding(bool seen) async {
    hasSeenOnboardingObs.value = seen;
    await _storage.write(hasSeenOnboardingKey, seen);
  }

  ThemeMode get themeMode =>
      isDarkMode.value ? ThemeMode.dark : ThemeMode.light;

  Locale get locale => Locale(languageCode.value);

  bool get isArabic => languageCode.value == 'ar';

  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  Future<void> setDarkMode(bool dark) async {
    if (isDarkMode.value == dark) return;
    isDarkMode.value = dark;
    if (!Get.testMode) {
      Get.changeThemeMode(themeMode);
    }
    unawaited(_storage.write(_isDarkModeKey, dark));
  }

  Future<void> toggleTheme() => setDarkMode(!isDarkMode.value);

  Future<void> setLanguage(String code) async {
    final normalized = code == 'en' ? 'en' : 'ar';
    if (languageCode.value == normalized) return;
    languageCode.value = normalized;
    final nextLocale = Locale(normalized);
    Get.locale = nextLocale;
    if (!Get.testMode) {
      unawaited(Get.updateLocale(nextLocale));
    }
    unawaited(_storage.write(_languageCodeKey, normalized));
  }

  Future<void> toggleLanguage() => setLanguage(isArabic ? 'en' : 'ar');
}
