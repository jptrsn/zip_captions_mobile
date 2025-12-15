import '../../models/speech_locale.dart';

/// Abstract interface that all recognition engines must implement
abstract class SpeechRecognitionService {
  /// Initialize the service and request permissions
  Future<bool> initialize();

  /// Start listening for speech
  Future<bool> startListening({
    String? localeId,
    required Function(String interimText) onInterimResult,
    required Function(String finalText) onFinalResult,
    required Function(String error) onError,
  });

  /// Pause listening (continue recording but ignore results)
  /// Returns true if successfully paused
  Future<bool> pause();

  /// Resume listening (start processing results again)
  /// Returns true if successfully resumed
  Future<bool> resume();

  /// Stop listening
  Future<void> stopListening();

  /// Check if service is available on this device
  Future<bool> isAvailable();

  /// Get list of available locales for speech recognition
  Future<List<SpeechLocale>> getAvailableLocales();

  /// Get the name of this recognition engine
  String get engineName;

  /// Dispose resources
  Future<void> dispose();
}
