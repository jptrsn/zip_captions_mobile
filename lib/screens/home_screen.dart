import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/recording_provider.dart';
import 'settings_screen.dart';
import 'recording_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _startRecording(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RecordingScreen()),
    );
  }

  void _navigateToRecording(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RecordingScreen()),
    );
  }

  void _navigateToSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );
  }

  Future<void> _stopRecording(BuildContext context) async {
    final recordingProvider = Provider.of<RecordingProvider>(
      context,
      listen: false,
    );

    final l10n = AppLocalizations.of(context)!;

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.stopRecording),
          content: const Text('Are you sure you want to stop this recording?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.stopRecording),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await recordingProvider.stopRecording();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final recordingProvider = Provider.of<RecordingProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zip Captions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _navigateToSettings(context),
            tooltip: l10n.settings,
          ),
        ],
      ),
      body: recordingProvider.hasActiveSession
          ? _buildActiveSessionView(context)
          : _buildIdleView(context),
    );
  }

  Widget _buildIdleView(BuildContext context) {
    return Center(
      child: FloatingActionButton.large(
        onPressed: () => _startRecording(context),
        child: const Icon(Icons.mic, size: 40),
      ),
    );
  }

  Widget _buildActiveSessionView(BuildContext context) {
    final recordingProvider = Provider.of<RecordingProvider>(context);
    final l10n = AppLocalizations.of(context)!;

    return GestureDetector(
      onTap: () => _navigateToRecording(context),
      onLongPress: () => _stopRecording(context),
      child: Column(
        children: [
          // Recording status indicator
          Container(
            padding: const EdgeInsets.all(16),
            color: recordingProvider.isPaused
                ? Colors.orange.withOpacity(0.2)
                : Colors.green.withOpacity(0.2),
            child: Row(
              children: [
                Icon(
                  recordingProvider.isPaused
                      ? Icons.pause
                      : Icons.fiber_manual_record,
                  color: recordingProvider.isPaused
                      ? Colors.orange
                      : Colors.red,
                ),
                const SizedBox(width: 8),
                Text(
                  recordingProvider.isPaused ? l10n.paused : l10n.recording,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                const Text('Tap to view • Long press to stop'),
              ],
            ),
          ),

          // Current segment preview (if available)
          if (recordingProvider.currentSegment.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.centerLeft,
              child: Text(
                recordingProvider.currentSegment,
                style: Theme.of(context).textTheme.bodyLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

          // Finalized segments count
          if (recordingProvider.finalizedSegments.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '${recordingProvider.finalizedSegments.length} segments captured',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
              ),
            ),

          const Spacer(),

          // Large mic button to return to recording
          Padding(
            padding: const EdgeInsets.only(bottom: 48),
            child: FloatingActionButton.large(
              onPressed: () => _navigateToRecording(context),
              child: const Icon(Icons.mic, size: 40),
            ),
          ),
        ],
      ),
    );
  }
}
