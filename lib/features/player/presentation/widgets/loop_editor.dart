import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/audio_position.dart';
import '../../../../core/utils/duration_formatter.dart';
import 'waveform_painter.dart';

/// The waveform, and the slider that chooses the part to repeat.
class LoopEditor extends StatelessWidget {
  final List<double> waveform;
  final Duration position;
  final Duration duration;
  final Duration loopStart;
  final Duration loopEnd;
  final ValueChanged<Duration> onSeek;
  final void Function(Duration start, Duration end) onLoopChanged;

  const LoopEditor({
    super.key,
    required this.waveform,
    required this.position,
    required this.duration,
    required this.loopStart,
    required this.loopEnd,
    required this.onSeek,
    required this.onLoopChanged,
  });

  @override
  Widget build(BuildContext context) {
    final startFraction = fractionOf(loopStart, duration);
    final endFraction = fractionOf(loopEnd, duration, ifEmpty: 1);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTapDown: (details) {
            if (duration == Duration.zero) return;
            final width = MediaQuery.of(context).size.width;
            onSeek(timeAt(details.localPosition.dx / width, duration));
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
                positionPercent: fractionOf(position, duration),
                loopStartPercent: startFraction,
                loopEndPercent: endFraction,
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
                values: RangeValues(startFraction, endFraction),
                activeColor: AppColors.primary,
                inactiveColor: Colors.grey[800],
                onChanged: (values) => onLoopChanged(
                  timeAt(values.start, duration),
                  timeAt(values.end, duration),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final time in [loopStart, loopEnd])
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
