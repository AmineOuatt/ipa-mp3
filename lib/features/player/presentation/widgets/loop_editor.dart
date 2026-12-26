import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../services/loop_player.dart';
import 'waveform_painter.dart';

/// The waveform, and the slider that chooses the part to repeat.
class LoopEditor extends StatelessWidget {
  const LoopEditor({super.key, required this.player, required this.waveform});

  final LoopPlayer player;
  final List<double> waveform;

  @override
  Widget build(BuildContext context) {
    final loopStart = player.fractionOf(player.loopStart);
    final loopEnd = player.fractionOf(player.loopEnd, ifEmpty: 1);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTapDown: (details) {
            if (player.duration == Duration.zero) return;
            final width = MediaQuery.of(context).size.width;
            player.seek(player.timeAt(details.localPosition.dx / width));
          },
          child: Container(
            height: 72,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface.withAlpha(230),
              borderRadius: BorderRadius.circular(12),
            ),
            child: CustomPaint(
              painter: WaveformPainter(
                samples: waveform,
                positionPercent: player.fractionOf(player.position),
                loopStartPercent: loopStart,
                loopEndPercent: loopEnd,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 88,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RangeSlider(
                values: RangeValues(loopStart, loopEnd),
                activeColor: AppColors.primary,
                inactiveColor: Colors.grey[800],
                onChanged: (values) {
                  player.setLoop(
                    player.timeAt(values.start),
                    player.timeAt(values.end),
                  );
                  if (player.position < player.loopStart ||
                      player.position > player.loopEnd) {
                    player.seek(player.loopStart);
                  }
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final time in [player.loopStart, player.loopEnd])
                      Text(
                        formatDurationWithMs(time),
                        style: const TextStyle(color: Colors.grey),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
