import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../services/loop_player.dart';

/// The buttons that set the loop, the buttons that play, and the progress.
class PlaybackControls extends StatelessWidget {
  const PlaybackControls({
    super.key,
    required this.player,
    required this.stayInLoop,
    required this.onTogglePlaying,
    required this.onSkipAudio,
    required this.onLoopEdited,
    required this.onSaveSegment,
  });

  final LoopPlayer player;

  /// Whether the progress slider stops at the ends of the loop.
  final bool stayInLoop;
  final VoidCallback onTogglePlaying;

  /// Called with 1 for the next audio, and -1 for the previous one.
  final ValueChanged<int> onSkipAudio;
  final VoidCallback onLoopEdited;

  /// Null when there is no audio to save a segment of.
  final VoidCallback? onSaveSegment;

  static const _skip = Duration(seconds: 5);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLoopButtons(),
        const SizedBox(height: 8),
        _buildPlayButtons(),
        const SizedBox(height: 2),
        _buildProgress(context),
      ],
    );
  }

  Widget _buildLoopButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          tooltip: 'Loop mode',
          icon: Icon(
            player.isLooping ? Icons.repeat_on : Icons.repeat,
            color: player.isLooping ? AppColors.primary : Colors.grey,
            size: 22,
          ),
          onPressed: () {
            HapticFeedback.selectionClick();
            player.toggleLooping();
          },
        ),
        _loopButton('Set Start', player.startLoopHere),
        _loopButton('Reset', () {
          player.clearLoop();
          player.seek(Duration.zero);
        }),
        _loopButton('Set End', player.endLoopHere),
        IconButton(
          tooltip: 'Save segment',
          icon: const Icon(Icons.bookmark_add, color: Colors.white, size: 22),
          onPressed: onSaveSegment,
        ),
      ],
    );
  }

  Widget _loopButton(String label, VoidCallback editLoop) {
    return InkWell(
      onTap: () {
        HapticFeedback.mediumImpact();
        editLoop();
        onLoopEdited();
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildPlayButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Previous Audio',
          iconSize: 28,
          icon: const Icon(Icons.skip_previous_rounded, color: Colors.white),
          onPressed: () => onSkipAudio(-1),
        ),
        _skipButton('Pass -5s', Icons.replay_5_rounded, -_skip),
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
              player.isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.black,
            ),
            onPressed: () {
              HapticFeedback.mediumImpact();
              onTogglePlaying();
            },
          ),
        ),
        _skipButton('Pass +5s', Icons.forward_5_rounded, _skip),
        IconButton(
          tooltip: 'Next Audio',
          iconSize: 28,
          icon: const Icon(Icons.skip_next_rounded, color: Colors.white),
          onPressed: () => onSkipAudio(1),
        ),
      ],
    );
  }

  Widget _skipButton(String tooltip, IconData icon, Duration offset) {
    return IconButton(
      tooltip: tooltip,
      iconSize: 26,
      icon: Icon(icon, color: Colors.white),
      onPressed: () {
        HapticFeedback.selectionClick();
        player.skip(offset);
      },
    );
  }

  Widget _buildProgress(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 18,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: Colors.grey[800],
              thumbColor: Colors.white,
              trackHeight: 3.0,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.0),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10.0),
            ),
            child: Slider(
              value: player.fractionOf(player.position),
              onChanged: (value) {
                final position = player.timeAt(value);
                if (player.isLooping && stayInLoop) {
                  player.seekInsideLoop(position);
                } else {
                  player.seek(position);
                }
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final time in [player.position, player.duration])
                Text(
                  formatDurationWithMs(time),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 10,
                    height: 1.0,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
