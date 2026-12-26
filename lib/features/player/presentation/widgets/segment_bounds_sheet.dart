import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../models/models.dart';

typedef SegmentBounds = ({Duration start, Duration end});

/// Asks where [segment] starts and ends. Returns null if the user cancels.
Future<SegmentBounds?> showSegmentBounds(
  BuildContext context, {
  required LoopBookmark segment,
  required Duration audioLength,
  required Duration Function() position,
}) {
  return showModalBottomSheet<SegmentBounds>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _SegmentBoundsSheet(segment, audioLength, position),
  );
}

class _SegmentBoundsSheet extends StatefulWidget {
  const _SegmentBoundsSheet(this.segment, this.audioLength, this.position);

  final LoopBookmark segment;
  final Duration audioLength;

  /// Where the audio is now. It keeps playing behind the sheet.
  final Duration Function() position;

  @override
  State<_SegmentBoundsSheet> createState() => _SegmentBoundsSheetState();
}

class _SegmentBoundsSheetState extends State<_SegmentBoundsSheet> {
  static const _shortest = Duration(milliseconds: 500);

  late Duration _start = widget.segment.start;
  late Duration _end = widget.segment.end;

  Duration _within(Duration position) {
    if (position < Duration.zero) return Duration.zero;
    return position > widget.audioLength ? widget.audioLength : position;
  }

  void _drag(RangeValues values) {
    var start = Duration(milliseconds: values.start.round());
    var end = Duration(milliseconds: values.end.round());
    if (end - start < _shortest) {
      if (end + _shortest <= widget.audioLength) {
        end = start + _shortest;
      } else {
        start = _within(end - _shortest);
      }
    }
    setState(() {
      _start = start;
      _end = end;
    });
  }

  void _startHere() => setState(() {
    _start = _within(widget.position());
    if (_end <= _start) _end = _within(_start + _shortest);
  });

  void _endHere() => setState(() {
    _end = _within(widget.position());
    if (_end <= _start) _start = _within(_end - _shortest);
  });

  @override
  Widget build(BuildContext context) {
    final length = widget.audioLength;
    const grey = TextStyle(color: Colors.grey);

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
          Text('Full audio: 00:00 - ${formatDuration(length)}', style: grey),
          const SizedBox(height: 8),
          RangeSlider(
            values: RangeValues(
              _within(_start).inMilliseconds.toDouble(),
              _within(_end).inMilliseconds.toDouble(),
            ),
            max: length.inMilliseconds.toDouble(),
            activeColor: AppColors.primary,
            inactiveColor: Colors.grey[800],
            labels: RangeLabels(formatDuration(_start), formatDuration(_end)),
            onChanged: _drag,
          ),
          const SizedBox(height: 8),
          Text('Start: ${formatDuration(_start)}', style: grey),
          const SizedBox(height: 4),
          _buildHereButton(
            'Set start to current position',
            Icons.flag,
            _startHere,
          ),
          const SizedBox(height: 12),
          Text('End: ${formatDuration(_end)}', style: grey),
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
                child: const Text('CANCEL', style: grey),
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
