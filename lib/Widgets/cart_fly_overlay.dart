import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:auth_test/theme/premium_theme.dart';

/// Plays a "fly to cart" arc animation when an item is added.
///
/// Shows a food icon that flies from the [startGlobal] position to the
/// [endGlobal] position in a parabolic arc, then removes itself.
///
/// Usage (call from the widget that has the add-to-cart button):
/// ```dart
/// CartFlyOverlay.trigger(
///   context: context,
///   startGlobal: itemCardRect.center,
///   endGlobal: cartButtonRect.center,
/// );
/// ```
class CartFlyOverlay {
  /// Shows the fly animation given two global screen coordinates.
  static void trigger({
    required BuildContext context,
    required Offset startGlobal,
    required Offset endGlobal,
    IconData icon = Icons.fastfood_rounded,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (_) => _CartFlyWidget(
        start: startGlobal,
        end: endGlobal,
        icon: icon,
        onDone: () => entry.remove(),
      ),
    );

    overlay.insert(entry);
  }
}

class _CartFlyWidget extends StatefulWidget {
  const _CartFlyWidget({
    required this.start,
    required this.end,
    required this.icon,
    required this.onDone,
  });

  final Offset start;
  final Offset end;
  final IconData icon;
  final VoidCallback onDone;

  @override
  State<_CartFlyWidget> createState() => _CartFlyWidgetState();
}

class _CartFlyWidgetState extends State<_CartFlyWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _progress;
  late final Animation<double> _size;
  late final Animation<double> _opacity;

  /// How high above the midpoint the arc peaks (negative = upward).
  static const double _arcHeight = -120.0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );

    _progress = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    _size = Tween<double>(begin: 32, end: 18).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeIn),
    );
    _opacity = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 1.0), weight: 70),
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 0.0), weight: 30),
    ]).animate(_ctrl);

    _ctrl.forward().then((_) => widget.onDone());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// Computes a quadratic Bézier point along the arc.
  Offset _arcPosition(double t) {
    final dx = widget.end.dx - widget.start.dx;
    final dy = widget.end.dy - widget.start.dy;
    final midX = widget.start.dx + dx * 0.5;
    final midY = widget.start.dy + dy * 0.5 + _arcHeight;

    // Quadratic Bézier: P = (1-t)²·P0 + 2(1-t)t·P1 + t²·P2
    final mt = 1 - t;
    return Offset(
      mt * mt * widget.start.dx + 2 * mt * t * midX + t * t * widget.end.dx,
      mt * mt * widget.start.dy + 2 * mt * t * midY + t * t * widget.end.dy,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final pos = _arcPosition(_progress.value);
        final size = _size.value;
        final rotation = _progress.value * math.pi * 0.5;

        return Positioned(
          left: pos.dx - size / 2,
          top: pos.dy - size / 2,
          child: Opacity(
            opacity: _opacity.value,
            child: Transform.rotate(
              angle: rotation,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  gradient: PremiumTheme.accentGradient,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55FF7A18),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Icon(
                  widget.icon,
                  color: Colors.white,
                  size: size * 0.55,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
