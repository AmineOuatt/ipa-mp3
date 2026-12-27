import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/audio_position.dart';
import '../../core/utils/duration_formatter.dart';
import '../../services/audio_handler.dart';

/// A small player at the bottom of the other screens. It is hidden while no
/// audio is open, and tapping its name goes back to the main screen.
class CustomAudioNotificationBar extends StatelessWidget {
  const CustomAudioNotificationBar({super.key});

  @override
  Widget build(BuildContext context) {
    final player = appPlayer;

    return StreamBuilder<PlayerState>(
      stream: player.playerStateStream,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final hasSource = (player.duration ?? Duration.zero) > Duration.zero;
        final isIdle =
            state == null || state.processingState == ProcessingState.idle;
        if (!hasSource && isIdle) return const SizedBox.shrink();

        return StreamBuilder<MediaItem?>(
          stream: appAudioHandler?.mediaItem ?? Stream.value(null),
          builder: (context, snapshot) =>
              _buildBar(context, snapshot.data, state?.playing ?? false),
        );
      },
    );
  }

  Widget _buildBar(BuildContext context, MediaItem? media, bool isPlaying) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary.withAlpha(70)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(160),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildProgress(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _openPlayer(context),
                    child: _buildIcon(isPlaying),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _openPlayer(context),
                      child: _buildTitle(media),
                    ),
                  ),
                  _buildControls(isPlaying),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds a widget again each time the position changes.
  Widget _withPosition(
    Widget Function(Duration position, Duration total) build,
  ) {
    return StreamBuilder<Duration>(
      stream: appPlayer.positionStream,
      builder: (context, snapshot) => build(
        snapshot.data ?? Duration.zero,
        appPlayer.duration ?? Duration.zero,
      ),
    );
  }

  Widget _buildProgress() {
    return _withPosition(
      (position, total) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        child: LinearProgressIndicator(
          value: fractionOf(position, total).clamp(0.0, 1.0),
          minHeight: 2.5,
          backgroundColor: Colors.white10,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildIcon(bool isPlaying) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(30),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        isPlaying ? Icons.music_note_rounded : Icons.pause_rounded,
        color: AppColors.primary,
        size: 22,
      ),
    );
  }

  Widget _buildTitle(MediaItem? media) {
    final artist = media?.artist ?? 'Audio Player';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          media?.title ?? 'MP360 Audio',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 2),
        _withPosition(
          (position, total) => Text(
            '$artist • ${formatDuration(position)} / ${formatDuration(total)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey[400], fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _buildControls(bool isPlaying) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSkipButton(
          'Previous Audio',
          Icons.skip_previous_rounded,
          () => appAudioHandler?.skipToPrevious(),
        ),
        const SizedBox(width: 6),
        _buildSeekButton(
          'Pass -5s',
          Icons.replay_5_rounded,
          () => appAudioHandler?.rewind(),
        ),
        const SizedBox(width: 6),
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            tooltip: isPlaying ? 'Pause' : 'Play',
            iconSize: 20,
            padding: EdgeInsets.zero,
            icon: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: Colors.black,
            ),
            onPressed: () {
              HapticFeedback.mediumImpact();
              isPlaying ? appPlayer.pause() : appPlayer.play();
            },
          ),
        ),
        const SizedBox(width: 6),
        _buildSeekButton(
          'Pass +5s',
          Icons.forward_5_rounded,
          () => appAudioHandler?.fastForward(),
        ),
        const SizedBox(width: 6),
        _buildSkipButton(
          'Next Audio',
          Icons.skip_next_rounded,
          () => appAudioHandler?.skipToNext(),
        ),
      ],
    );
  }

  Widget _buildSkipButton(String tooltip, IconData icon, VoidCallback action) =>
      _buildButton(tooltip, Icon(icon, color: Colors.white), 22, action);

  Widget _buildSeekButton(String tooltip, IconData icon, VoidCallback action) =>
      _buildButton(tooltip, Icon(icon, color: Colors.white70), 20, action);

  Widget _buildButton(
    String tooltip,
    Icon icon,
    double size,
    VoidCallback action,
  ) {
    return IconButton(
      tooltip: tooltip,
      iconSize: size,
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(),
      icon: icon,
      onPressed: () {
        HapticFeedback.selectionClick();
        action();
      },
    );
  }

  void _openPlayer(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
