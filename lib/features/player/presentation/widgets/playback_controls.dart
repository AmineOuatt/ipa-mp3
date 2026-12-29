import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/audio_position.dart';
import '../../../../core/utils/duration_formatter.dart';
import 'pill_button.dart';

/// The buttons that choose the part to repeat, and save it.
class LoopButtons extends StatelessWidget {
  final bool isLooping;
  final VoidCallback onToggleLooping;
  final VoidCallback onSetStart;
  final VoidCallback onReset;
  final VoidCallback onSetEnd;

  /// Null when there is no audio to save a segment of.
  final VoidCallback? onSaveSegment;

  const LoopButtons({
    super.key,
    required this.isLooping,
    required this.onToggleLooping,
    required this.onSetStart,
    required this.onReset,
    required this.onSetEnd,
    required this.onSaveSegment,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          tooltip: 'Loop mode',
          icon: Icon(
            isLooping ? Icons.repeat_on : Icons.repeat,
            color: isLooping ? AppColors.primary : Colors.grey,
            size: 22,
          ),
          onPressed: onToggleLooping,
        ),
        _buildButton('Set Start', onSetStart),
        _buildButton('Reset', onReset),
        _buildButton('Set End', onSetEnd),
        IconButton(
          tooltip: 'Save segment',
          icon: const Icon(Icons.bookmark_add, color: Colors.white, size: 22),
          onPressed: onSaveSegment,
        ),
      ],
    );
  }

  /// It gets smaller where large text has no room.
  Widget _buildButton(String label, VoidCallback onTap) => Flexible(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: PillButton(
        label: label,
        onTap: onTap,
        fontSize: 12,
        horizontalPadding: 12,
      ),
    ),
  );
}

/// Previous, 5 seconds back, play or pause, 5 seconds forward, and next.
class PlayButtons extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onPrevious;
  final VoidCallback onBack;
  final VoidCallback onTogglePlaying;
  final VoidCallback onForward;
  final VoidCallback onNext;

  /// Shown at the end of the row, if any.
  final Widget? lastButton;

  const PlayButtons({
    super.key,
    required this.isPlaying,
    required this.onPrevious,
    required this.onBack,
    required this.onTogglePlaying,
    required this.onForward,
    required this.onNext,
    this.lastButton,
  });

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Keeps the play button in the middle.
        if (lastButton != null) const SizedBox(width: 48),
        _buildButton(
          'Previous Audio',
          Icons.skip_previous_rounded,
          28,
          onPrevious,
        ),
        _buildButton('Pass -5s', Icons.replay_5_rounded, 26, onBack),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            iconSize: 40,
            padding: const EdgeInsets.all(10),
            icon: Icon(
              isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.black,
            ),
            onPressed: onTogglePlaying,
          ),
        ),
        _buildButton('Pass +5s', Icons.forward_5_rounded, 26, onForward),
        _buildButton('Next Audio', Icons.skip_next_rounded, 28, onNext),
        ?lastButton,
      ],
    );
    // A small phone has no room for all of them.
    return FittedBox(fit: BoxFit.scaleDown, child: row);
  }

  Widget _buildButton(
    String tooltip,
    IconData icon,
    double size,
    VoidCallback onPressed,
  ) {
    return IconButton(
      tooltip: tooltip,
      iconSize: size,
      icon: Icon(icon, color: Colors.white),
      onPressed: onPressed,
    );
  }
}

/// Where the player is in the whole audio.
class PlaybackProgress extends StatelessWidget {
  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;

  const PlaybackProgress({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 18,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: Colors.grey[800],
              thumbColor: Colors.white,
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
            ),
            child: Slider(
              value: fractionOf(position, duration),
              onChanged: (value) => onSeek(timeAt(value, duration)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final time in [position, duration])
                Text(
                  formatDurationWithMs(time),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 10,
                    height: 1,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
