import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../models/models.dart';

/// Where the audio is inside [segment], as if the segment were the whole audio.
class SegmentProgress extends StatelessWidget {
  const SegmentProgress({
    super.key,
    required this.segment,
    required this.position,
    required this.onSeek,
  });

  final LoopBookmark segment;
  final Duration position;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    const grey = TextStyle(color: Colors.grey, fontSize: 12);
    final length = segment.end - segment.start;
    var passed = position - segment.start;
    if (passed > length) passed = length;
    if (passed.isNegative) passed = Duration.zero;

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: Colors.grey[800],
            thumbColor: Colors.white,
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          ),
          child: Slider(
            value: length > Duration.zero
                ? passed.inMilliseconds / length.inMilliseconds
                : 0,
            onChanged: (value) => onSeek(segment.start + length * value),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatDuration(passed), style: grey),
              Text(formatDuration(length), style: grey),
            ],
          ),
        ),
      ],
    );
  }
}
