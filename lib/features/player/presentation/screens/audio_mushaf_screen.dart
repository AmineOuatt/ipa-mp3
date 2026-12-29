import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../models/models.dart';
import '../widgets/playback_controls.dart';
import '../widgets/recited_mushaf.dart';

/// The mushaf of the whole audio, with the play buttons of the main screen.
class AudioMushafScreen extends StatefulWidget {
  final AudioPlayer player;

  /// The open audio. It changes with next and previous.
  final SavedAudioEntry? Function() openAudio;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onPrevious;
  final VoidCallback onBack;
  final VoidCallback onTogglePlaying;
  final VoidCallback onForward;
  final VoidCallback onNext;

  const AudioMushafScreen({
    super.key,
    required this.player,
    required this.openAudio,
    required this.onSeek,
    required this.onPrevious,
    required this.onBack,
    required this.onTogglePlaying,
    required this.onForward,
    required this.onNext,
  });

  @override
  State<AudioMushafScreen> createState() => _AudioMushafScreenState();
}

class _AudioMushafScreenState extends State<AudioMushafScreen> {
  late final List<StreamSubscription> _subscriptions;

  @override
  void initState() {
    super.initState();
    void update(_) => setState(() {});
    _subscriptions = [
      widget.player.positionStream.listen(update),
      widget.player.durationStream.listen(update),
      widget.player.playerStateStream.listen(update),
    ];
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final audio = widget.openAudio();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          l10n.wholeAudio,
          style: const TextStyle(
            fontSize: 12,
            letterSpacing: 1.5,
            color: Colors.grey,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildMushaf(audio, l10n)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  Text(
                    audio?.name ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  PlaybackProgress(
                    position: widget.player.position,
                    duration: widget.player.duration ?? Duration.zero,
                    onSeek: widget.onSeek,
                  ),
                  const SizedBox(height: 4),
                  PlayButtons(
                    isPlaying: widget.player.playing,
                    onPrevious: widget.onPrevious,
                    onBack: widget.onBack,
                    onTogglePlaying: widget.onTogglePlaying,
                    onForward: widget.onForward,
                    onNext: widget.onNext,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMushaf(SavedAudioEntry? audio, AppLocalizations l10n) {
    final ayahs = audio?.ayahs;
    if (audio == null || ayahs == null || !audio.hasMushaf) {
      // Next and previous can open an audio that was never split.
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.mushafUnknown,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
        ),
      );
    }
    final found = ayahs.of(ayahs.reading);
    return RecitedMushaf(
      player: widget.player,
      ayahs: ayahs,
      reading: ayahs.reading,
      start: found.first.start,
      end: found.last.end,
      partId: audio.path,
    );
  }
}
