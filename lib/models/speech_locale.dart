/// Represents a speech recognition locale available on the device
/// Package-agnostic model so we can swap recognition engines
class SpeechLocale {
  /// Locale identifier (e.g., "en_US", "fr_CA")
  final String localeId;

  /// Human-readable name (e.g., "English (United States)")
  final String name;

  const SpeechLocale({required this.localeId, required this.name});

  /// Extract just the language code (e.g., "en" from "en_US")
  String get languageCode {
    return localeId.split('_').first;
  }

  @override
  String toString() => '$name ($localeId)';
}
