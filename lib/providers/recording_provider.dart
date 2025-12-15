import 'package:flutter/material.dart';
import '../services/speech/speech_recognition_service.dart';
import '../services/speech/speech_service_manager.dart';

/// Manages the state of a recording session
///
/// This provider:
/// - Controls the speech recognition service
/// - Manages recording state (recording, paused)
/// - Accumulates current and finalized segments
/// - Provides methods to start, pause, resume, and stop recording
class RecordingProvider extends ChangeNotifier {
  SpeechRecognitionService? _speechService;
  bool _isRecording = false;
  bool _isPaused = false;
  String _currentSegment = '';
  final List<String> _finalizedSegments = [];
  String? _errorMessage;

  // Getters
  bool get isRecording => _isRecording;
  bool get isPaused => _isPaused;
  String get currentSegment => _currentSegment;
  List<String> get finalizedSegments => List.unmodifiable(_finalizedSegments);
  String? get errorMessage => _errorMessage;
  bool get hasActiveSession => _isRecording || _finalizedSegments.isNotEmpty;

  /// Start a new recording session
  Future<bool> startRecording({String? localeId}) async {
    print('[RecordingProvider] Starting recording with locale: $localeId');

    // Create service if needed
    _speechService ??= SpeechServiceManager.createService(
      RecognitionEngine.platform,
    );

    // Initialize and wait for permission
    print('[RecordingProvider] Initializing service...');
    final initialized = await _speechService!.initialize();

    if (!initialized) {
      print(
        '[RecordingProvider] Initialization failed - permission denied or unavailable',
      );
      _errorMessage =
          'Microphone permission is required. Please grant permission and try again.';
      notifyListeners();
      return false;
    }

    print('[RecordingProvider] Service initialized, checking availability...');
    final available = await _speechService!.isAvailable();

    if (!available) {
      print('[RecordingProvider] Service not available');
      _errorMessage = 'Speech recognition is not available on this device.';
      notifyListeners();
      return false;
    }

    // Start listening
    print('[RecordingProvider] Starting to listen...');
    final success = await _speechService!.startListening(
      localeId: localeId,
      onInterimResult: (text) {
        print('[RecordingProvider] Interim: "$text"');
        _currentSegment = text;
        notifyListeners();
      },
      onFinalResult: (text) {
        print('[RecordingProvider] Final: "$text"');
        if (text.isNotEmpty) {
          _finalizedSegments.add(text);
          _currentSegment = '';
          notifyListeners();
        }
      },
      onError: (error) {
        print('[RecordingProvider] Error: $error');
        _errorMessage = error;
        _isRecording = false;
        notifyListeners();
      },
    );

    if (success) {
      _isRecording = true;
      _isPaused = false;
      _errorMessage = null;
      notifyListeners();
    } else {
      _errorMessage = 'Failed to start recording. Please try again.';
      notifyListeners();
    }

    return success;
  }

  /// Pause the current recording session
  Future<bool> pauseRecording() async {
    if (_speechService == null || !_isRecording) {
      return false;
    }

    print('[RecordingProvider] Pausing recording');
    final success = await _speechService!.pause();

    if (success) {
      _isPaused = true;
      notifyListeners();
    }

    return success;
  }

  /// Resume the current recording session
  Future<bool> resumeRecording() async {
    if (_speechService == null || !_isRecording) {
      return false;
    }

    print('[RecordingProvider] Resuming recording');
    final success = await _speechService!.resume();

    if (success) {
      _isPaused = false;
      notifyListeners();
    }

    return success;
  }

  /// Stop the current recording session
  Future<void> stopRecording() async {
    if (_speechService == null) {
      return;
    }

    print('[RecordingProvider] Stopping recording');
    await _speechService!.stopListening();

    _isRecording = false;
    _isPaused = false;
    notifyListeners();
  }

  /// Manually finalize the current segment and start a new one
  /// Useful when auto-finalization isn't working well
  void manuallyFinalizeSegment() {
    if (_currentSegment.isNotEmpty) {
      print(
        '[RecordingProvider] Manual finalization (${_currentSegment.length} chars)',
      );
      _finalizedSegments.add(_currentSegment);
      _currentSegment = '';
      notifyListeners();
    }
  }

  /// Clear the current session data
  /// Call this when navigating away from recording/viewing a session
  void clearSession() {
    print('[RecordingProvider] Clearing session');
    _currentSegment = '';
    _finalizedSegments.clear();
    _errorMessage = null;
    _isRecording = false;
    _isPaused = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _speechService?.dispose();
    super.dispose();
  }
}
