import 'package:flutter/material.dart';
import 'package:auth_test/theme/premium_theme.dart';

/// Continuous gradient shimmer text — the "Deccan Crown" animated brand title.
///
/// Uses a sliding [LinearGradient] via [ShaderMask] driven by a looping
/// [AnimationController]. Zero overhead when the widget is offscreen because
/// Flutter's layer tree skips hidden widgets.
///
/// Usage:
/// ```dart
/// ShimmerText(
///   'Deccan Crown',
///   style: PremiumTheme.titleStyle(size: 20),
/// )
/// ```
class ShimmerText extends StatefulWidget {
  const ShimmerText(
    this.text, {
    Key? key,
    required this.style,
    this.colors = const [
      PremiumTheme.accent,
      PremiumTheme.accentStrong,
      PremiumTheme.accentSoft,
      PremiumTheme.accent,
    ],
    this.duration = const Duration(milliseconds: 1800),
  }) : super(key: key);

  final String text;
  final TextStyle style;
  final List<Color> colors;
  final Duration duration;

  @override
  State<ShimmerText> createState() => _ShimmerTextState();
}

class _ShimmerTextState extends State<ShimmerText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final offset = _ctrl.value;
        return ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: widget.colors,
            stops: const [0.0, 0.4, 0.7, 1.0],
            begin: Alignment(-1.5 + offset * 3, 0),
            end: Alignment(-0.5 + offset * 3, 0),
            tileMode: TileMode.clamp,
          ).createShader(bounds),
          child: Text(
            widget.text,
            style: widget.style.copyWith(color: Colors.white),
          ),
        );
      },
    );
  }
}
