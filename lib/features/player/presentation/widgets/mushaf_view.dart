import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/surah_names.dart';
import '../../../../models/models.dart';
import '../../../../services/mushaf.dart';

/// The whole mushaf. It opens at the first ayah of the segment, and follows the
/// recitation until the user scrolls.
class MushafView extends StatefulWidget {
  final Mushaf mushaf;

  /// The first and the last ayah of the segment, as places in the mushaf.
  final (int, int) segment;

  /// The place of the ayah that is recited, or null.
  final ValueListenable<int?> current;

  const MushafView({
    super.key,
    required this.mushaf,
    required this.segment,
    required this.current,
  });

  @override
  State<MushafView> createState() => MushafViewState();
}

class MushafViewState extends State<MushafView> {
  /// How long the mushaf stays where the user has scrolled.
  static const _rest = Duration(seconds: 5);

  final ScrollController _controller = ScrollController(
    keepScrollOffset: false,
  );

  /// The parts of pages that are built now.
  final Set<_PagePartState> _parts = {};

  /// The ayah at the top when the mushaf opens. The text before it goes above
  /// the centre of the scroll view and the rest below, so that no height has
  /// to be known.
  late int _anchor = widget.segment.$1;
  int _openings = 0;
  bool _isUserScrolling = false;
  Timer? _restTimer;

  bool get _isFollowing => !_isUserScrolling && _restTimer == null;

  @override
  void initState() {
    super.initState();
    widget.current.addListener(_follow);
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  @override
  void didUpdateWidget(MushafView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current != widget.current) {
      oldWidget.current.removeListener(_follow);
      widget.current.addListener(_follow);
    }
    if (oldWidget.segment != widget.segment ||
        oldWidget.mushaf != widget.mushaf) {
      _stopResting();
      _isUserScrolling = false;
      _openAt(widget.segment.$1);
    }
  }

  @override
  void dispose() {
    widget.current.removeListener(_follow);
    _stopResting();
    _controller.dispose();
    super.dispose();
  }

  void _stopResting() {
    _restTimer?.cancel();
    _restTimer = null;
  }

  void _openAt(int place) {
    _anchor = place;
    _openings++;
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _stopResting();
      _isUserScrolling = true;
    } else if (notification is ScrollEndNotification && _isUserScrolling) {
      _isUserScrolling = false;
      _restTimer = Timer(_rest, () {
        _restTimer = null;
        _follow();
      });
    }
    return false;
  }

  /// Scrolls to the ayah that is recited, if it is not on the screen.
  void _follow() {
    final place = widget.current.value;
    if (!mounted || !_isFollowing || place == null) return;
    if (!_controller.hasClients) return;

    final part = _parts.where((part) => part.has(place)).firstOrNull;
    final top = part?.topOf(place);
    if (top == null) {
      // It is far away, so there is nothing to scroll through.
      setState(() => _openAt(place));
      return;
    }

    final (start, height) = top;
    final position = _controller.position;
    final screen = position.viewportDimension;
    final distance = start - position.pixels;
    if (distance >= 0 && distance + height <= screen) return;

    // Some lines stay above it, unless it needs the whole screen.
    final above = max(0.0, min(screen * 0.15, screen - height));
    _controller.animateTo(
      (start - above).clamp(position.minScrollExtent, double.infinity),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mushaf = widget.mushaf;
    final page = mushaf.ayahs[_anchor].page;
    final (first, end) = mushaf.placesOf(page);
    final hasTextAbove = first < _anchor;
    // How many pages come before the part of this page that is above.
    final above = hasTextAbove ? 1 : 0;
    const center = ValueKey('center');

    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: CustomScrollView(
          key: ValueKey(_openings),
          controller: _controller,
          center: center,
          slivers: [
            SliverList.builder(
              itemCount: page - 1 + above,
              itemBuilder: (context, index) => hasTextAbove && index == 0
                  ? _buildPart(first, _anchor)
                  : _buildPage(page - 1 - index + above),
            ),
            SliverList.builder(
              key: center,
              itemCount: mushaf.pageCount - page + 1,
              itemBuilder: (context, index) => index == 0
                  ? _buildPart(_anchor, end, page: page)
                  : _buildPage(page + index),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(int page) {
    final (first, end) = widget.mushaf.placesOf(page);
    return _buildPart(first, end, page: page);
  }

  Widget _buildPart(int first, int end, {int? page}) => _PagePart(
    key: ValueKey(first),
    view: this,
    mushaf: widget.mushaf,
    first: first,
    end: end,
    page: page,
    segment: widget.segment,
    current: widget.current,
  );
}

/// The ayahs of one page, or of a part of it. [page] is written under them,
/// unless the page goes on.
class _PagePart extends StatefulWidget {
  final MushafViewState view;
  final Mushaf mushaf;
  final int first;
  final int end;
  final int? page;
  final (int, int) segment;
  final ValueListenable<int?> current;

  const _PagePart({
    super.key,
    required this.view,
    required this.mushaf,
    required this.first,
    required this.end,
    required this.page,
    required this.segment,
    required this.current,
  });

  @override
  State<_PagePart> createState() => _PagePartState();
}

class _PagePartState extends State<_PagePart> {
  /// The texts of this part, by their first ayah. A new surah starts another.
  late final Map<int, GlobalKey> _texts = {
    for (var place = widget.first; place < widget.end; place++)
      if (place == widget.first || widget.mushaf.ayahs[place].number == 1)
        place: GlobalKey(),
  };

  late int? _current = _currentHere();

  bool has(int place) => place >= widget.first && place < widget.end;

  int? _currentHere() {
    final place = widget.current.value;
    return place != null && has(place) ? place : null;
  }

  @override
  void initState() {
    super.initState();
    widget.view._parts.add(this);
    widget.current.addListener(_onCurrent);
  }

  @override
  void dispose() {
    widget.current.removeListener(_onCurrent);
    widget.view._parts.remove(this);
    super.dispose();
  }

  /// Only the pages where the green ayah comes or goes are drawn again.
  void _onCurrent() {
    final current = _currentHere();
    if (current != _current) setState(() => _current = current);
  }

  String _textOf(int place) {
    final ayah = widget.mushaf.ayahs[place];
    // The number stays on the line of the last word.
    return '${ayah.text}\u00A0${arabicDigits(ayah.number)}';
  }

  /// Where the ayah [place] starts in the scroll view, and its height.
  (double, double)? topOf(int place) {
    final first = _texts.keys.lastWhere((first) => first <= place);
    final text = _texts[first]!.currentContext?.findRenderObject();
    if (text is! RenderParagraph || !text.hasSize) return null;

    var start = 0;
    for (var i = first; i < place; i++) {
      start += _textOf(i).length + 1;
    }
    final boxes = text.getBoxesForSelection(
      TextSelection(
        baseOffset: start,
        extentOffset: start + _textOf(place).length,
      ),
    );
    if (boxes.isEmpty) return null;
    final rect = boxes
        .map((box) => box.toRect())
        .reduce((all, box) => all.expandToInclude(box));
    final offset = RenderAbstractViewport.of(
      text,
    ).getOffsetToReveal(text, 0, rect: rect).offset;
    return (offset, rect.height);
  }

  @override
  Widget build(BuildContext context) {
    final firsts = _texts.keys.toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, first) in firsts.indexed) ...[
            if (widget.mushaf.ayahs[first].number == 1) ..._buildTitle(first),
            _buildText(
              first,
              i + 1 < firsts.length ? firsts[i + 1] : widget.end,
            ),
          ],
          if (widget.page != null) _buildPageNumber(widget.page!),
        ],
      ),
    );
  }

  TextStyle _style(int place, {double size = 22}) {
    final (first, last) = widget.segment;
    return TextStyle(
      fontFamily: switch (widget.mushaf.reading) {
        Reading.hafs => 'UthmanicHafs',
        Reading.warsh => 'UthmanicWarsh',
      },
      fontSize: size,
      height: 2,
      letterSpacing: 0,
      color: place >= first && place <= last
          ? Colors.white
          : AppColors.otherText,
    );
  }

  Widget _buildText(int first, int end) {
    return Text.rich(
      key: _texts[first],
      TextSpan(
        style: _style(-1),
        children: [
          for (var place = first; place < end; place++) ...[
            TextSpan(
              text: _textOf(place),
              style: _style(place).copyWith(
                backgroundColor: place == _current ? AppColors.ayah : null,
              ),
            ),
            const TextSpan(text: ' '),
          ],
        ],
      ),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
    );
  }

  /// The name of the surah in a frame, then the basmala.
  List<Widget> _buildTitle(int place) {
    final ayah = widget.mushaf.ayahs[place];
    return [
      Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.selectedBorder.withAlpha(140)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          'سورة ${arabicSurahNames[ayah.surah - 1]}',
          textAlign: TextAlign.center,
          style: _style(place, size: 20),
        ),
      ),
      if (widget.mushaf.hasBasmalaBefore(ayah))
        Text(
          widget.mushaf.basmala,
          textAlign: TextAlign.center,
          style: _style(place, size: 20),
        ),
    ];
  }

  Widget _buildPageNumber(int page) {
    const line = Expanded(child: Divider(color: Colors.white12));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          line,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              '$page',
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ),
          line,
        ],
      ),
    );
  }
}
