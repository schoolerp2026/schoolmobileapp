import 'package:flutter/material.dart';

/// Oval drag-up pill placed at the top ("upside") of the bottom task bar.
/// Dragging the oval handle upward triggers [onBack].
class SwipeUpBackHandle extends StatefulWidget {
  const SwipeUpBackHandle({
    super.key,
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  State<SwipeUpBackHandle> createState() => _SwipeUpBackHandleState();
}

class _SwipeUpBackHandleState extends State<SwipeUpBackHandle> {
  static const _triggerDistance = 18.0;
  static const _triggerVelocity = -180.0;

  double _dragDistanceY = 0;
  bool _triggered = false;

  void _handleDragStart(DragStartDetails details) {
    _dragDistanceY = 0;
    _triggered = false;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (_triggered) return;
    setState(() {
      _dragDistanceY += details.delta.dy;
    });
    if (_dragDistanceY <= -_triggerDistance) {
      _triggered = true;
      widget.onBack();
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (!_triggered && (velocity < _triggerVelocity || _dragDistanceY <= -_triggerDistance)) {
      widget.onBack();
    }
    if (mounted) {
      setState(() {
        _dragDistanceY = 0;
        _triggered = false;
      });
    }
  }

  void _handleDragCancel() {
    if (!mounted) return;
    setState(() {
      _dragDistanceY = 0;
      _triggered = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final visualLift = _dragDistanceY.clamp(-10.0, 0.0);
    final isPulling = visualLift < -2.0;

    return Semantics(
      label: 'Drag up to go back',
      child: GestureDetector(
        key: const ValueKey('taskbar-back-handle'),
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: _handleDragStart,
        onVerticalDragUpdate: _handleDragUpdate,
        onVerticalDragEnd: _handleDragEnd,
        onVerticalDragCancel: _handleDragCancel,
        child: SizedBox(
          width: double.infinity,
          height: 22,
          child: Center(
            child: Transform.translate(
              offset: Offset(0, visualLift * 0.45),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: isPulling ? 64 : 52,
                height: 7,
                decoration: BoxDecoration(
                  color: isPulling
                      ? colors.primary
                      : colors.outlineVariant.withValues(alpha: 0.95),
                  borderRadius: const BorderRadius.all(Radius.elliptical(28, 6)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact bottom bar with an oval swipe-up back handle for secondary screens.
class SwipeUpBackBar extends StatelessWidget {
  const SwipeUpBackBar({
    super.key,
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: SwipeUpBackHandle(onBack: onBack),
        ),
      ),
    );
  }
}
