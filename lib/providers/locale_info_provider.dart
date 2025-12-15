import 'package:flutter/material.dart';
import '../services/speech/speech_service_manager.dart';
import '../models/speech_locale.dart';

/// Provides information about available speech recognition locales
///
/// This provider:
/// - Queries available locales from the speech service
/// - Caches them for UI access
/// - Provides helpers to filter by language
class LocaleInfoProvider extends ChangeNotifier {
  List<SpeechLocale> _availableLocales = [];
  bool _isLoaded = false;

  List<SpeechLocale> get availableLocales => _availableLocales;
  bool get isLoaded => _isLoaded;

  /// Load available locales from the speech service
  Future<void> loadLocales() async {
    if (_isLoaded) return;

    try {
      print('[LocaleInfoProvider] Loading locales...');
      final service = SpeechServiceManager.createService(
        RecognitionEngine.platform,
      );
      print(
        '[LocaleInfoProvider] Service created, calling getAvailableLocales...',
      );
      final locales = await service.getAvailableLocales();
      print('[LocaleInfoProvider] Got ${locales.length} locales');
      for (var locale in locales) {
        print('[LocaleInfoProvider]   - ${locale.localeId}: ${locale.name}');
      }
      _availableLocales = locales;
      _isLoaded = true;
      notifyListeners();
    } catch (e) {
      print('[LocaleInfoProvider] Error loading locales: $e');
      print('[LocaleInfoProvider] Stack trace: ${StackTrace.current}');
      _availableLocales = [];
      _isLoaded = true;
      notifyListeners();
    }
  }

  /// Get all available locales for a specific language code
  /// Example: getLocalesForLanguage('en') returns all en_US, en_GB, etc.
  List<SpeechLocale> getLocalesForLanguage(String languageCode) {
    return _availableLocales
        .where((locale) => locale.localeId.startsWith(languageCode))
        .toList();
  }
}
