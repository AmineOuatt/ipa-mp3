import 'package:flutter/material.dart';

/// How the pages of the app come and go. A swipe anywhere on a page leaves it,
/// and the page follows the finger:
///
/// * from left to right for a page that came from the side. In Arabic, the
///   sides are the other way round.
/// * down for a page that came from below, a `fullscreenDialog`.
///
/// Sliders, and lists that scroll in the same direction, keep their own swipes.
class SwipeTransitionsBuilder extends PageTransitionsBuilder {
  const SwipeTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final isDown = route.fullscreenDialog;
    final isLeftToRight = Directionality.of(context) == TextDirection.ltr;
    // The page is exactly under the finger, and otherwise slows down.
    final curved = route.popGestureInProgress
        ? animation
        : CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
    return Stack(
      fit: StackFit.expand,
      children: [
        // The page before is darker while it is covered.
        IgnorePointer(
          child: FadeTransition(
            opacity: animation,
            child: const ColoredBox(color: Colors.black54),
          ),
        ),
        SlideTransition(
          position: Tween(
            begin: isDown
                ? const Offset(0, 1)
                : Offset(isLeftToRight ? 1 : -1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: _SwipeBack(
            route: route,
            isDown: isDown,
            direction: isDown || isLeftToRight ? 1 : -1,
            child: child,
          ),
        ),
      ],
    );
  }
}

class _SwipeBack extends StatefulWidget {
  final PageRoute<Object?> route;
  final bool isDown;

  /// 1 if the page leaves to the right or down, -1 if it leaves to the left.
  final int direction;
  final Widget child;

  const _SwipeBack({
    required this.route,
    required this.isDown,
    required this.direction,
    required this.child,
  });

  @override
  State<_SwipeBack> createState() => _SwipeBackState();
}

class _SwipeBackState extends State<_SwipeBack> {
  /// How much of the page is still there, from 1 to 0. Null if there is no
  /// swipe.
  double? _shown;

  double get _length =>
      widget.isDown ? context.size!.height : context.size!.width;

  /// The rules of `popGestureEnabled`, which refuses a page from below.
  bool get _canLeave {
    final route = widget.route;
    return route.isCurrent &&
        !route.isFirst &&
        !route.willHandlePopInternally &&
        route.popDisposition == RoutePopDisposition.pop &&
        route.animation!.isCompleted &&
        !route.popGestureInProgress;
  }

  @override
  void dispose() {
    // The page is gone in the middle of a swipe. While there is a swipe, the
    // app does not answer to other touches.
    if (_shown != null) {
      final navigator = widget.route.navigator;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator?.mounted ?? false) navigator!.didStopUserGesture();
      });
    }
    super.dispose();
  }

  void _start(DragStartDetails details) {
    if (!_canLeave) return;
    _shown = 1;
    widget.route.handleStartBackGesture(progress: 1);
  }

  void _update(DragUpdateDetails details) {
    final shown = _shown;
    if (shown == null) return;
    final part = details.primaryDelta! * widget.direction / _length;
    _shown = (shown - part).clamp(0.0, 1.0);
    widget.route.handleUpdateBackGestureProgress(progress: _shown!);
  }

  void _end(DragEndDetails details) {
    final shown = _shown;
    if (shown == null) return;
    _shown = null;
    final speed = details.primaryVelocity! * widget.direction / _length;
    final leaves = speed.abs() > 1 ? speed > 0 : shown < 0.7;
    leaves ? _leave() : widget.route.handleCancelBackGesture();
  }

  /// Goes on from where the finger left the page.
  void _leave() {
    final navigator = widget.route.navigator;
    final animation = widget.route.animation;
    if (navigator == null || animation == null) return;
    if (widget.route.isCurrent) navigator.pop();
    if (!animation.isAnimating) {
      navigator.didStopUserGesture();
      return;
    }
    void onStatus(AnimationStatus status) {
      if (status.isAnimating) return;
      animation.removeStatusListener(onStatus);
      navigator.didStopUserGesture();
    }

    animation.addStatusListener(onStatus);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragStart: widget.isDown ? null : _start,
      onHorizontalDragUpdate: widget.isDown ? null : _update,
      onHorizontalDragEnd: widget.isDown ? null : _end,
      onVerticalDragStart: widget.isDown ? _start : null,
      onVerticalDragUpdate: widget.isDown ? _update : null,
      onVerticalDragEnd: widget.isDown ? _end : null,
      child: widget.child,
    );
  }
}
