import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';
import '../../../../services/auto_segments.dart';
import '../../../../services/mushaf.dart';
import 'mushaf_view.dart';

/// The mushaf in its frame, for the part of an audio from [start] to [end]. It
/// follows the [player].
class RecitedMushaf extends StatefulWidget {
  final AudioPlayer player;
  final AudioAyahs ayahs;
  final Reading reading;
  final Duration start;
  final Duration end;

  /// Another part always opens at its beginning.
  final String partId;

  const RecitedMushaf({
    super.key,
    required this.player,
    required this.ayahs,
    required this.reading,
    required this.start,
    required this.end,
    required this.partId,
  });

  @override
  State<RecitedMushaf> createState() => _RecitedMushafState();
}

class _RecitedMushafState extends State<RecitedMushaf> {
  Mushaf? _mushaf;

  /// The first and the last ayah of the part, as places in the mushaf.
  late (int, int) _part;

  /// The same widget is given back at every build, because this one is built
  /// again each time that the position moves.
  MushafView? _view;

  /// The place in the mushaf of the ayah that is recited.
  ValueNotifier<int?> _current = ValueNotifier(null);

  late final StreamSubscription<Duration> _positions;

  @override
  void initState() {
    super.initState();
    _loadMushaf();
    _positions = widget.player.positionStream.listen(_onPosition);
  }

  @override
  void didUpdateWidget(RecitedMushaf oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reading != widget.reading) {
      _mushaf = null;
      _view = null;
      _loadMushaf();
      return;
    }
    final isNew = oldWidget.partId != widget.partId;
    final hasChanged =
        isNew ||
        oldWidget.start != widget.start ||
        oldWidget.end != widget.end ||
        oldWidget.ayahs != widget.ayahs;
    if (hasChanged && _mushaf != null) _openPart(isNew: isNew);
  }

  @override
  void dispose() {
    _positions.cancel();
    _current.dispose();
    super.dispose();
  }

  Future<void> _loadMushaf() async {
    final mushaf = await Mushaf.load(widget.reading);
    if (!mounted || mushaf.reading != widget.reading) return;
    setState(() {
      _mushaf = mushaf;
      _openPart(isNew: true);
    });
  }

  void _openPart({required bool isNew}) {
    _part = _findPart();
    if (isNew) {
      // The view of the part before still listens to the old one.
      final old = _current;
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      _current = ValueNotifier(_placeAt(widget.player.position));
    }
    _view = MushafView(
      key: ValueKey(widget.partId),
      mushaf: _mushaf!,
      segment: _part,
      current: _current,
    );
  }

  /// A segment of the user may have no ayah: then it is the next one.
  (int, int) _findPart() {
    final mushaf = _mushaf!;
    final inside = widget.ayahs.between(
      widget.reading,
      widget.start,
      widget.end,
    );
    if (limitsOf(inside) case (final first, final last)) {
      return (mushaf.placeOf(first), mushaf.placeOf(last));
    }
    final ayahs = widget.ayahs.of(widget.reading);
    final next = ayahs.where((ayah) => ayah.end > widget.start).firstOrNull;
    final place = mushaf.placeOf(next ?? ayahs.last);
    return (place, place);
  }

  /// The place in the mushaf of the ayah that is recited at [position].
  int? _placeAt(Duration position) {
    final index = widget.ayahs.at(widget.reading, position);
    if (index == null) return null;
    // A player that goes to the start of the part can stop a little before it,
    // at the end of another ayah.
    final (first, last) = _part;
    final ayah = widget.ayahs.of(widget.reading)[index];
    return _mushaf!.placeOf(ayah).clamp(first, last);
  }

  void _onPosition(Duration position) {
    if (_mushaf != null) _current.value = _placeAt(position);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: _view ?? const Center(child: CircularProgressIndicator()),
    );
  }
}
