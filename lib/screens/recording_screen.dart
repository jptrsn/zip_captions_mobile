import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/recording_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/settings_provider.dart';
import '../l10n/app_localizations.dart';

/// Main recording screen for live speech-to-text
///
/// This screen:
/// - Auto-starts recording on mount
/// - Shows live captions and finalized segments
/// - Has auto-hiding app bar (except when paused/stopped)
/// - Supports smart scrolling with "jump to live" button
class RecordingScreen extends StatefulWidget {
  const RecordingScreen({super.key});

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen> {
  @override
  void initState() {
    super.initState();
    // Auto-start recording when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startRecording();
    });
  }

  Future<void> _startRecording() async {
    final recordingProvider = Provider.of<RecordingProvider>(
      context,
      listen: false,
    );
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);

    final success = await recordingProvider.startRecording(
      localeId: localeProvider.speechLocaleId,
    );

    if (!success && mounted) {
      final l10n = AppLocalizations.of(context)!;
      // Show error dialog
      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(l10n.error),
            content: Text(recordingProvider.errorMessage ?? l10n.unknownError),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Navigator.of(context).pop(); // Go back to home
                },
                child: Text(l10n.ok),
              ),
            ],
          );
        },
      );
    }
  }

  Future<void> _handleBack() async {
    // Just navigate back - recording continues in background
    Navigator.of(context).pop();
  }

  Future<void> _handlePause() async {
    final recordingProvider = Provider.of<RecordingProvider>(
      context,
      listen: false,
    );

    if (recordingProvider.isPaused) {
      await recordingProvider.resumeRecording();
    } else {
      await recordingProvider.pauseRecording();
    }
  }

  Future<void> _handleStop() async {
    final recordingProvider = Provider.of<RecordingProvider>(
      context,
      listen: false,
    );

    await recordingProvider.stopRecording();
    // Stay on this screen to show final transcript
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final recordingProvider = Provider.of<RecordingProvider>(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _handleBack,
          tooltip: l10n.ok, // Temporary - we'll add proper tooltip later
        ),
        title: Text(
          recordingProvider.isPaused
              ? l10n.paused
              : recordingProvider.isRecording
              ? l10n.recording
              : 'Zip Captions',
        ),
        actions: [
          if (recordingProvider.currentSegment.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.check_circle_outline),
              tooltip: 'Finalize current segment',
              onPressed: () => recordingProvider.manuallyFinalizeSegment(),
            ),
          if (recordingProvider.isRecording)
            IconButton(
              icon: Icon(
                recordingProvider.isPaused ? Icons.play_arrow : Icons.pause,
              ),
              onPressed: _handlePause,
              tooltip: recordingProvider.isPaused
                  ? l10n.resumeRecording
                  : l10n.pauseRecording,
            ),
          if (recordingProvider.isRecording)
            IconButton(
              icon: const Icon(Icons.stop),
              onPressed: _handleStop,
              tooltip: l10n.stopRecording,
              color: Colors.red,
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final recordingProvider = Provider.of<RecordingProvider>(context);
    final l10n = AppLocalizations.of(context)!;

    // Show pause overlay when paused
    if (recordingProvider.isPaused) {
      return Stack(children: [_buildTranscriptView(), _buildPauseOverlay()]);
    }

    return _buildTranscriptView();
  }

  Widget _buildTranscriptView() {
    final recordingProvider = Provider.of<RecordingProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);

    // For now, simple display - we'll make this smart in next step
    final isTopToBottom =
        settingsProvider.scrollDirection == ScrollDirection.topToBottom;

    return Column(
      mainAxisAlignment: isTopToBottom
          ? MainAxisAlignment.start
          : MainAxisAlignment.end,
      children: [
        // Current segment (pinned)
        if (recordingProvider.currentSegment.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            width: double.infinity,
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              recordingProvider.currentSegment,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),

        // Finalized segments
        Expanded(
          child: ListView.builder(
            reverse: !isTopToBottom,
            padding: const EdgeInsets.all(16),
            itemCount: recordingProvider.finalizedSegments.length,
            itemBuilder: (context, index) {
              final segments = recordingProvider.finalizedSegments;
              final segment = isTopToBottom
                  ? segments[segments.length - 1 - index]
                  : segments[index];

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  segment,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPauseOverlay() {
    final l10n = AppLocalizations.of(context)!;

    return GestureDetector(
      onTap: _handlePause, // Tap to resume
      child: Container(
        color: Colors.black54,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.pause_circle_outline, size: 120, color: Colors.white),
              const SizedBox(height: 16),
              Text(
                l10n.tapToResume,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
