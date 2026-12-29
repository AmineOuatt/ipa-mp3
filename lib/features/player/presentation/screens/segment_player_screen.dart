import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/audio_position.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../models/models.dart';
import '../widgets/cover_switch.dart';
import '../widgets/pill_button.dart';
import '../widgets/recited_mushaf.dart';
import '../widgets/segment_bounds_sheet.dart';

/// Plays one saved segment, as if it were the whole audio.
class SegmentPlayerScreen extends StatefulWidget {
  final AudioPlayer player;
  final List<LoopBookmark> segments;
  final int initialIndex;
  final String trackName;

  /// The ayahs of the audio, if it was split. The mushaf needs them.
  final AudioAyahs? ayahs;

  /// Called when another segment starts.
  final ValueChanged<LoopBookmark> onSegmentChanged;
  final VoidCallback onSegmentsUpdated;

  const SegmentPlayerScreen({
    super.key,
    required this.player,
    required this.segments,
    required this.initialIndex,
    required this.trackName,
    this.ayahs,
    required this.onSegmentChanged,
    required this.onSegmentsUpdated,
  });

  @override
  State<SegmentPlayerScreen> createState() => _SegmentPlayerScreenState();
}

class _SegmentPlayerScreenState extends State<SegmentPlayerScreen> {
  static const _skip = Duration(seconds: 5);
  static const _showsMushafKey = 'showsMushaf';

  bool _isPlaying = true;
  bool _isLooping = true;
  late int _currentIndex = widget.initialIndex;
  late Duration _position = _segment.start;

  bool _showsMushaf = false;

  late final StreamSubscription<Duration> _positionSubscription;
  late final StreamSubscription<PlayerState> _stateSubscription;

  LoopBookmark get _segment => widget.segments[_currentIndex];
  bool get _isLastSegment => _currentIndex == widget.segments.length - 1;

  @override
  void initState() {
    super.initState();
    _loadView();
    _positionSubscription = widget.player.positionStream.listen(_onPosition);
    _stateSubscription = widget.player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _isPlaying = state.playing);
      // The audio may stop a little before the end of its last segment.
      if (state.processingState == ProcessingState.completed &&
          widget.player.position > _segment.start) {
        _onEnd();
      }
    });
  }

  @override
  void dispose() {
    _positionSubscription.cancel();
    _stateSubscription.cancel();
    super.dispose();
  }

  // The mushaf

  bool get _hasMushaf => widget.ayahs?.of(_reading).isNotEmpty ?? false;

  /// The reading that the segment was made with, or the last one that the user
  /// chose for this audio.
  Reading get _reading {
    final reading = _segment.reading;
    final ayahs = widget.ayahs;
    if (reading != null && ayahs != null && ayahs.of(reading).isNotEmpty) {
      return reading;
    }
    return ayahs?.reading ?? Reading.hafs;
  }

  Future<void> _loadView() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _showsMushaf = prefs.getBool(_showsMushafKey) ?? false);
  }

  Future<void> _changeView(bool showsMushaf) async {
    HapticFeedback.selectionClick();
    setState(() => _showsMushaf = showsMushaf);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_showsMushafKey, showsMushaf);
  }

  // Playing

  void _onPosition(Duration position) {
    if (!mounted) return;
    setState(() => _position = position);
    if (position >= _segment.end) _onEnd();
  }

  void _onEnd() {
    if (_isLooping) {
      widget.player.seek(_segment.start);
    } else if (_isLastSegment) {
      widget.player.pause();
    } else {
      _playSegment(_currentIndex + 1);
    }
  }

  void _playSegment(int index) {
    setState(() {
      _currentIndex = index;
      _position = _segment.start;
    });
    widget.onSegmentChanged(_segment);
    widget.player.seek(_segment.start);
  }

  /// Goes to the start of the segment, or to the previous one from there.
  void _goToPrevious() {
    HapticFeedback.mediumImpact();
    final isAtStart = (_position - _segment.start).inSeconds < 3;
    _playSegment(
      isAtStart && _currentIndex > 0 ? _currentIndex - 1 : _currentIndex,
    );
  }

  void _goToNext() {
    HapticFeedback.mediumImpact();
    if (_isLastSegment) {
      widget.player.seek(_segment.end);
    } else {
      _playSegment(_currentIndex + 1);
    }
  }

  void _skipBy(Duration offset) {
    HapticFeedback.selectionClick();
    Duration target = _position + offset;
    if (target > _segment.end) target = _segment.end;
    if (target < _segment.start) target = _segment.start;
    widget.player.seek(target);
  }

  void _toggleLooping() {
    HapticFeedback.selectionClick();
    setState(() => _isLooping = !_isLooping);
  }

  void _togglePlaying() {
    HapticFeedback.mediumImpact();
    if (_isPlaying) {
      widget.player.pause();
      return;
    }
    // After the last segment, it starts again.
    if (_position >= _segment.end ||
        widget.player.processingState == ProcessingState.completed) {
      widget.player.seek(_segment.start);
    }
    widget.player.play();
  }

  Future<void> _editBounds() async {
    final segment = _segment;
    final bounds = await showSegmentBoundsSheet(
      context,
      segment: segment,
      audioDuration:
          widget.player.duration ??
          (segment.end > Duration.zero
              ? segment.end
              : const Duration(seconds: 1)),
      position: () => _position,
    );
    if (bounds == null || !mounted) return;
    setState(() {
      _segment.start = bounds.start;
      _segment.end = bounds.end;
    });
    widget.player.seek(_segment.start);
    widget.onSegmentsUpdated();
  }

  @override
  Widget build(BuildContext context) {
    final showsMushaf = _showsMushaf && _hasMushaf;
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
        title: const Text(
          'PLAYING SEGMENT',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 1.5,
            color: Colors.grey,
          ),
        ),
        centerTitle: true,
        actions: [
          CoverSwitch(
            showsMushaf: showsMushaf,
            hasMushaf: _hasMushaf,
            onChanged: _changeView,
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: showsMushaf ? _buildWithMushaf() : _buildWithCover(),
    );
  }

  Widget _buildWithMushaf() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: RecitedMushaf(
            player: widget.player,
            ayahs: widget.ayahs!,
            reading: _reading,
            start: _segment.start,
            end: _segment.end,
            partId: _segment.id,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _segment.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                widget.trackName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              _buildProgress(),
              _buildSkipButtons(),
              const SizedBox(height: 6),
              _buildControls(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWithCover() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Center(child: _buildArtwork())),
          const SizedBox(height: 40),
          Text(
            _segment.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.trackName,
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 32),
          _buildProgress(),
          const SizedBox(height: 24),
          _buildSkipButtons(),
          const SizedBox(height: 24),
          _buildControls(),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildArtwork() {
    final size = MediaQuery.of(context).size.width * 0.8;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceElevated, AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(128),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Center(
        child: Icon(Icons.music_note, size: 80, color: Colors.grey),
      ),
    );
  }

  /// Where the audio is inside the segment.
  Widget _buildProgress() {
    final duration = _segment.end - _segment.start;
    Duration position = _position - _segment.start;
    if (position > duration) position = duration;
    if (position.isNegative) position = Duration.zero;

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
            value: fractionOf(position, duration),
            onChanged: (value) =>
                widget.player.seek(_segment.start + timeAt(value, duration)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final time in [position, duration])
                Text(
                  formatDuration(time),
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSkipButtons() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [_buildSkipButton('-5s', -_skip), _buildSkipButton('+5s', _skip)],
  );

  Widget _buildSkipButton(String label, Duration offset) => PillButton(
    label: label,
    onTap: () => _skipBy(offset),
    fontSize: 14,
    horizontalPadding: 16,
  );

  Widget _buildControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          icon: Icon(
            _isLooping ? Icons.repeat_on : Icons.repeat,
            color: _isLooping ? AppColors.primary : Colors.grey,
          ),
          onPressed: _toggleLooping,
        ),
        IconButton(
          iconSize: 36,
          icon: const Icon(Icons.skip_previous, color: Colors.white),
          onPressed: _goToPrevious,
        ),
        Container(
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            iconSize: 48,
            padding: const EdgeInsets.all(16),
            icon: Icon(
              _isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.black,
            ),
            onPressed: _togglePlaying,
          ),
        ),
        IconButton(
          iconSize: 36,
          icon: const Icon(Icons.skip_next, color: Colors.white),
          onPressed: _goToNext,
        ),
        IconButton(
          icon: const Icon(Icons.edit, color: Colors.white),
          tooltip: 'Edit segment bounds',
          onPressed: _editBounds,
        ),
      ],
    );
  }
}
