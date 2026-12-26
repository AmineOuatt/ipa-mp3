import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';
import '../../../../services/loop_player.dart';
import '../widgets/segment_bounds_sheet.dart';
import '../widgets/segment_controls.dart';
import '../widgets/segment_progress.dart';

/// Plays one segment of the open audio. The loop of [player] follows it.
class SegmentPlayerScreen extends StatefulWidget {
  const SegmentPlayerScreen({
    super.key,
    required this.player,
    required this.audio,
    required this.initialIndex,
    required this.onSegmentChanged,
    required this.onBoundsChanged,
  });

  final LoopPlayer player;
  final SavedAudioEntry audio;
  final int initialIndex;
  final ValueChanged<LoopBookmark> onSegmentChanged;
  final VoidCallback onBoundsChanged;

  @override
  State<SegmentPlayerScreen> createState() => _SegmentPlayerScreenState();
}

class _SegmentPlayerScreenState extends State<SegmentPlayerScreen> {
  late int _index = widget.initialIndex;

  /// Whether the player is on its way to another segment. Until it is there, its
  /// position says nothing about this one.
  bool _isMoving = false;

  LoopPlayer get _player => widget.player;
  List<LoopBookmark> get _segments => widget.audio.segments;
  LoopBookmark get _segment => _segments[_index];
  bool get _isLast => _index == _segments.length - 1;

  @override
  void initState() {
    super.initState();
    _player.addListener(_onPlayer);
  }

  @override
  void dispose() {
    _player.removeListener(_onPlayer);
    super.dispose();
  }

  void _onPlayer() {
    setState(() {});
    final hasEnded =
        !_isMoving && _player.isPlaying && _player.position >= _segment.end;
    // When looping, the player goes back to the start by itself.
    if (!hasEnded || _player.isLooping) return;
    _isLast ? _player.pause() : _goTo(_index + 1);
  }

  Future<void> _goTo(int index) async {
    _isMoving = true;
    setState(() => _index = index);
    widget.onSegmentChanged(_segment);
    _player.setLoop(_segment.start, _segment.end);
    await _player.seek(_segment.start);
    _isMoving = false;
  }

  void _goBack() {
    final passed = _player.position - _segment.start;
    if (passed.inSeconds >= 3 || _index == 0) {
      _player.seek(_segment.start);
    } else {
      _goTo(_index - 1);
    }
  }

  void _goForward() => _isLast ? _player.seek(_segment.end) : _goTo(_index + 1);

  Future<void> _togglePlaying() async {
    if (!_player.isPlaying && _player.position >= _segment.end) {
      await _goTo(_index);
    }
    _player.togglePlaying(widget.audio.path);
  }

  Future<void> _editBounds() async {
    final segment = _segment;
    final bounds = await showSegmentBounds(
      context,
      segment: segment,
      audioLength: _player.duration > Duration.zero
          ? _player.duration
          : (segment.end > Duration.zero
                ? segment.end
                : const Duration(seconds: 1)),
      position: () => _player.position,
    );
    if (bounds == null || !mounted) return;
    segment.start = bounds.start;
    segment.end = bounds.end;
    widget.onBoundsChanged();
    _goTo(_segments.indexOf(segment));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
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
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Center(child: _buildCover())),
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
              widget.audio.name,
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            SegmentProgress(
              segment: _segment,
              position: _player.position,
              onSeek: _player.seek,
            ),
            const SizedBox(height: 24),
            SegmentControls(
              isPlaying: _player.isPlaying,
              isLooping: _player.isLooping,
              onSkip: (offset) =>
                  _player.seekInsideLoop(_player.position + offset),
              onToggleLooping: _player.toggleLooping,
              onPrevious: _goBack,
              onTogglePlaying: _togglePlaying,
              onNext: _goForward,
              onEditBounds: _editBounds,
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildCover() {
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
      child: const Icon(Icons.music_note, size: 80, color: Colors.grey),
    );
  }
}
