import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'speech_recognition_service.dart';
import '../../models/speech_locale.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class PlatformSpeechService implements SpeechRecognitionService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;
  bool _shouldKeepListening = false;
  bool _isRestarting = false;
  bool _isPaused = false;
  String? _localeId;
  String _currentSegmentText = '';

  Function(String)? _onInterimResult;
  Function(String)? _onFinalResult;
  Function(String)? _onError;

  @override
  String get engineName => 'Platform Default (Google/Apple)';

  @override
  Future<bool> initialize() async {
    if (_isInitialized) {
      return true;
    }

    print('[PlatformSpeech] Initializing...');

    _isInitialized = await _speech.initialize(
      onError: (error) => print('[PlatformSpeech] ERROR: $error'),
      onStatus: (status) {
        print('[PlatformSpeech] Status: $status');

        // Restart when done to keep continuous listening
        if ((status == 'done' || status == 'notListening') &&
            _shouldKeepListening &&
            !_isRestarting) {
          // Finalize any current text before restarting
          if (_currentSegmentText.isNotEmpty) {
            print(
              '[PlatformSpeech] ✓ Finalizing on session end (${_currentSegmentText.length} chars)',
            );
            _onFinalResult?.call(_currentSegmentText);
            _currentSegmentText = '';
          }

          print('[PlatformSpeech] Session ended, restarting...');
          _restartListening();
        }
      },
    );

    print('[PlatformSpeech] Initialized: $_isInitialized');
    return _isInitialized;
  }

  @override
  Future<bool> isAvailable() async {
    print('[SpeechService] Checking availability...');
    return await _speech.initialize();
  }

  /// Get list of available locales for speech recognition on this device
  @override
  Future<List<SpeechLocale>> getAvailableLocales() async {
    print('[PlatformSpeech] getAvailableLocales called, kIsWeb: $kIsWeb');

    // Web browsers don't expose available locales via the API
    // So we provide a hardcoded list of commonly supported locales
    if (kIsWeb) {
      print('[PlatformSpeech] On web, returning hardcoded locales');
      return _getCommonWebLocales();
    }

    // On native platforms, query actual device locales
    if (!_isInitialized) {
      print('[PlatformSpeech] Not initialized, calling initialize...');
      final success = await initialize();
      print('[PlatformSpeech] Initialize result: $success');
    }

    print('[PlatformSpeech] Calling _speech.locales()...');
    final sttLocales = await _speech.locales();
    print('[PlatformSpeech] Got ${sttLocales.length} locales from device');

    return sttLocales
        .map(
          (locale) =>
              SpeechLocale(localeId: locale.localeId, name: locale.name),
        )
        .toList();
  }

  /// Returns commonly supported locales for web browsers
  List<SpeechLocale> _getCommonWebLocales() {
    return const [
      // English variants
      SpeechLocale(localeId: 'en-US', name: 'English (United States)'),
      SpeechLocale(localeId: 'en-GB', name: 'English (United Kingdom)'),
      SpeechLocale(localeId: 'en-AU', name: 'English (Australia)'),
      SpeechLocale(localeId: 'en-CA', name: 'English (Canada)'),
      SpeechLocale(localeId: 'en-IN', name: 'English (India)'),

      // French variants
      SpeechLocale(localeId: 'fr-FR', name: 'Français (France)'),
      SpeechLocale(localeId: 'fr-CA', name: 'Français (Canada)'),

      // Spanish variants
      SpeechLocale(localeId: 'es-ES', name: 'Español (España)'),
      SpeechLocale(localeId: 'es-MX', name: 'Español (México)'),
      SpeechLocale(localeId: 'es-US', name: 'Español (Estados Unidos)'),
      SpeechLocale(localeId: 'es-AR', name: 'Español (Argentina)'),
    ];
  }

  @override
  Future<bool> startListening({
    String? localeId,
    required Function(String interimText) onInterimResult,
    required Function(String finalText) onFinalResult,
    required Function(String error) onError,
  }) async {
    _onInterimResult = onInterimResult;
    _onFinalResult = onFinalResult;
    _localeId = localeId;
    _onError = onError;
    _currentSegmentText = '';
    _shouldKeepListening = true;

    if (!_isInitialized) {
      final success = await initialize();
      if (!success) {
        _shouldKeepListening = false;
        onError('Microphone permission required');
        return false;
      }
    }

    print(
      '[PlatformSpeech] Starting listener (locale: ${_localeId ?? "default"})',
    );

    await _speech.listen(
      onResult: (result) => _processResult(result, ''),
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.dictation,
        partialResults: true,
        cancelOnError: false,
      ),
      localeId: _localeId,
      listenFor: const Duration(hours: 1),
      pauseFor: const Duration(seconds: 15),
    );

    return true;
  }

  @override
  Future<bool> pause() async {
    print('[PlatformSpeech] Pausing...');
    _isPaused = true;
    return true;
  }

  @override
  Future<bool> resume() async {
    print('[PlatformSpeech] Resuming...');
    _isPaused = false;
    return true;
  }

  Future<void> _restartListening() async {
    if (!_shouldKeepListening || _isRestarting) {
      return;
    }

    _isRestarting = true;
    await Future.delayed(const Duration(milliseconds: 100));

    if (!_shouldKeepListening) {
      _isRestarting = false;
      return;
    }

    await _speech.listen(
      onResult: (result) => _processResult(result, ''),
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.dictation,
        partialResults: true,
        cancelOnError: false,
      ),
      localeId: _localeId,
      listenFor: const Duration(hours: 1),
      pauseFor: const Duration(seconds: 8),
    );

    _isRestarting = false;
  }

  /// Intelligently combine carried-over text with new text
  String _combineText(String existing, String newText) {
    if (existing.isEmpty) {
      return newText;
    }

    if (newText.isEmpty) {
      return existing;
    }

    // Check if newText already contains the existing text
    // (Web Speech API sometimes repeats previous results)
    if (newText.toLowerCase().startsWith(existing.toLowerCase())) {
      return newText;
    }

    // Check if there's overlap at the boundary
    final existingWords = existing.trim().split(' ');
    final newWords = newText.trim().split(' ');

    // Look for overlap (last few words of existing match first few words of new)
    int overlapLength = 0;
    for (int i = 1; i <= existingWords.length.clamp(0, 5); i++) {
      final lastWords = existingWords
          .sublist(existingWords.length - i)
          .join(' ')
          .toLowerCase();
      final firstWords = newWords
          .sublist(0, i.clamp(0, newWords.length))
          .join(' ')
          .toLowerCase();

      if (lastWords == firstWords) {
        overlapLength = i;
      }
    }

    if (overlapLength > 0) {
      // Remove the overlapping part from new text
      final uniqueNewWords = newWords.sublist(overlapLength);
      return '${existing.trim()} ${uniqueNewWords.join(' ')}';
    }

    // No overlap detected, just append with space
    return '${existing.trim()} ${newText.trim()}';
  }

  void _processResult(SpeechRecognitionResult result, String carryOverText) {
    if (_isPaused) return;

    if (result.finalResult) {
      final finalText = _combineText(carryOverText, result.recognizedWords);
      if (finalText.isNotEmpty) {
        print('[PlatformSpeech] ✓ Final segment (${finalText.length} chars)');
        _onFinalResult?.call(finalText);
        _currentSegmentText = '';
      }
    } else {
      final newText = _combineText(carryOverText, result.recognizedWords);

      // Check for content replacement (API returning unrelated text)
      if (_currentSegmentText.isNotEmpty && newText.length >= 20) {
        final commonPrefixLength = _getCommonPrefixLength(
          _currentSegmentText,
          newText,
        );

        // If less than 10% of current text is shared, it's a replacement
        if (commonPrefixLength < (_currentSegmentText.length * 0.1)) {
          print(
            '[PlatformSpeech] Content replaced, auto-finalizing (${_currentSegmentText.length} chars)',
          );
          _onFinalResult?.call(_currentSegmentText);
          _currentSegmentText = newText;
          _onInterimResult?.call(_currentSegmentText);
          return;
        }
      }

      // Normal rollback protection
      const int rollbackThreshold = 20;
      if (newText.length < _currentSegmentText.length - rollbackThreshold) {
        print(
          '[PlatformSpeech] Ignoring shorter interim (${newText.length} < ${_currentSegmentText.length})',
        );
        return;
      }

      _currentSegmentText = newText;
      _onInterimResult?.call(_currentSegmentText);
    }
  }

  int _getCommonPrefixLength(String a, String b) {
    int minLength = a.length < b.length ? a.length : b.length;
    for (int i = 0; i < minLength; i++) {
      if (a[i] != b[i]) return i;
    }
    return minLength;
  }

  @override
  Future<void> stopListening() async {
    print('[PlatformSpeech] Stopping');
    _shouldKeepListening = false;
    _isRestarting = false;

    // Finalize any remaining text
    if (_currentSegmentText.isNotEmpty) {
      _onFinalResult?.call(_currentSegmentText);
      _currentSegmentText = '';
    }

    await _speech.stop();
  }

  @override
  Future<void> dispose() async {
    print('[PlatformSpeech] Disposing...');
    await _speech.cancel();
    _isInitialized = false;
  }
}
