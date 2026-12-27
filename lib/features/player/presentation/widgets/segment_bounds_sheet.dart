import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../models/models.dart';

typedef SegmentBounds = ({Duration start, Duration end});

/// Asks where [segment] starts and ends. Returns null if the user cancels.
/// [position] tells where the audio is, as it may keep playing meanwhile.
Future<SegmentBounds?> showSegmentBoundsSheet(
  BuildContext context, {
  required LoopBookmark segment,
  required Duration audioDuration,
  required Duration Function() position,
}) {
  return showModalBottomSheet<SegmentBounds>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _SegmentBoundsSheet(
      segment: segment,
      audioDuration: audioDuration,
      position: position,
    ),
  );
}

class _SegmentBoundsSheet extends StatefulWidget {
  final LoopBookmark segment;
  final Duration audioDuration;
  final Duration Function() position;

  const _SegmentBoundsSheet({
    required this.segment,
    required this.audioDuration,
    required this.position,
  });

  @override
  State<_SegmentBoundsSheet> createState() => _SegmentBoundsSheetState();
}

class _SegmentBoundsSheetState extends State<_SegmentBoundsSheet> {
  static const _shortest = Duration(milliseconds: 500);
  static const _greyText = TextStyle(color: Colors.grey);

  late Duration _start = widget.segment.start;
  late Duration _end = widget.segment.end;

  /// [time], or the nearest time that is in the audio.
  Duration _inAudio(Duration time) {
    if (time < Duration.zero) return Duration.zero;
    return time > widget.audioDuration ? widget.audioDuration : time;
  }

  void _drag(RangeValues values) {
    setState(() {
      _start = Duration(milliseconds: values.start.round());
      _end = Duration(milliseconds: values.end.round());
      if (_end - _start >= _shortest) return;

      if (_end + _shortest <= widget.audioDuration) {
        _end = _start + _shortest;
      } else {
        _start = _inAudio(_end - _shortest);
      }
    });
  }

  void _startHere() {
    setState(() {
      _start = _inAudio(widget.position());
      if (_end <= _start) _end = _inAudio(_start + _shortest);
    });
  }

  void _endHere() {
    setState(() {
      _end = _inAudio(widget.position());
      if (_end <= _start) _start = _inAudio(_end - _shortest);
    });
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.audioDuration;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Edit Segment',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.grey),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Full audio: 00:00 - ${formatDuration(duration)}',
            style: _greyText,
          ),
          const SizedBox(height: 8),
          RangeSlider(
            values: RangeValues(
              _inAudio(_start).inMilliseconds.toDouble(),
              _inAudio(_end).inMilliseconds.toDouble(),
            ),
            max: duration.inMilliseconds.toDouble(),
            activeColor: AppColors.primary,
            inactiveColor: Colors.grey[800],
            labels: RangeLabels(formatDuration(_start), formatDuration(_end)),
            onChanged: _drag,
          ),
          const SizedBox(height: 8),
          Text('Start: ${formatDuration(_start)}', style: _greyText),
          const SizedBox(height: 4),
          _buildHereButton(
            'Set start to current position',
            Icons.flag,
            _startHere,
          ),
          const SizedBox(height: 12),
          Text('End: ${formatDuration(_end)}', style: _greyText),
          const SizedBox(height: 4),
          _buildHereButton(
            'Set end to current position',
            Icons.flag_circle,
            _endHere,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('CANCEL', style: _greyText),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                ),
                onPressed: () =>
                    Navigator.pop(context, (start: _start, end: _end)),
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHereButton(String label, IconData icon, VoidCallback onPressed) {
    return TextButton.icon(
      icon: Icon(icon, color: AppColors.primary),
      label: Text(label, style: const TextStyle(color: Colors.white)),
      onPressed: onPressed,
    );
  }
}
