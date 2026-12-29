import 'dart:async';

import 'package:flutter/material.dart';

/// For something on a page that is pulled open with a finger. It goes to the
/// nearest end when it is let go.
mixin SlidingState<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  /// From 0, closed, to 1, open.
  late final AnimationController slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );

  bool _isOpen = false;

  @override
  void dispose() {
    slide.dispose();
    super.dispose();
  }

  void open() {
    if (!_isOpen) setState(() => _isOpen = true);
    slide.animateTo(1, curve: Curves.easeOut);
  }

  void close() {
    if (_isOpen) setState(() => _isOpen = false);
    slide.animateBack(0, curve: Curves.easeOut);
  }

  /// [part] is how far the finger moved, as a part of the whole way.
  void dragBy(double part) => slide.value += part;

  /// [speed] is in whole ways per second.
  void endDrag(double speed) {
    final opens = speed.abs() > 1 ? speed > 0 : slide.value > 0.5;
    opens ? open() : close();
  }

  /// Makes the back button close this. Android must know before that the app
  /// will use the button, or it leaves the app: that is what [PopScope] does.
  Widget closedByBack({required Widget child}) {
    return PopScope(
      canPop: !_isOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !_isOpen || _isUnderAnother) return;
        // Later, because everything on the page is asked now, and what is
        // under this must still see it open.
        scheduleMicrotask(() {
          if (mounted) close();
        });
      },
      child: child,
    );
  }

  /// Whether something that is open covers this. It closes first.
  bool get _isUnderAnother {
    var isUnder = false;
    context.visitAncestorElements((element) {
      final state = element is StatefulElement ? element.state : null;
      isUnder = state is SlidingState && state._isOpen;
      return !isUnder;
    });
    return isUnder;
  }
}
