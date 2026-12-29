import 'package:flutter/material.dart';

/// For something on a page that is pulled open with a finger. It goes to the
/// nearest end when it is let go, and the back button closes it.
mixin SlidingState<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  /// From 0, closed, to 1, open.
  late final AnimationController slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );

  LocalHistoryEntry? _backEntry;

  @override
  void dispose() {
    slide.dispose();
    super.dispose();
  }

  void open() {
    if (_backEntry == null) {
      _backEntry = LocalHistoryEntry(onRemove: _slideBack);
      ModalRoute.of(context)?.addLocalHistoryEntry(_backEntry!);
    }
    slide.animateTo(1, curve: Curves.easeOut);
  }

  void close() {
    final entry = _backEntry;
    entry == null ? _slideBack() : entry.remove();
  }

  void _slideBack() {
    _backEntry = null;
    if (mounted) slide.animateBack(0, curve: Curves.easeOut);
  }

  /// [part] is how far the finger moved, as a part of the whole way.
  void dragBy(double part) => slide.value += part;

  /// [speed] is in whole ways per second.
  void endDrag(double speed) {
    final opens = speed.abs() > 1 ? speed > 0 : slide.value > 0.5;
    opens ? open() : close();
  }
}
