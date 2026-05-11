import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Scroll-aware fade + scale wrapper.
///
/// Wraps any widget and animates it from invisible+scaled-down to
/// fully visible+full-size as it enters the viewport while scrolling.
///
/// Usage:
/// ```dart
/// ScrollFadeItem(
///   scrollController: _scrollController,
///   child: YourWidget(),
/// )
/// ```
class ScrollFadeItem extends StatefulWidget {
  const ScrollFadeItem({
    Key? key,
    required this.child,
    this.delay = Duration.zero,
    this.startScale = 0.94,
    this.threshold = 80.0,
  }) : super(key: key);

  final Widget child;

  /// Optional stagger delay before the animation begins.
  final Duration delay;

  /// Scale at start of animation (0.0–1.0).
  final double startScale;

  /// How many pixels from the bottom edge the item starts animating.
  final double threshold;

  @override
  State<ScrollFadeItem> createState() => _ScrollFadeItemState();
}

class _ScrollFadeItemState extends State<ScrollFadeItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;

  bool _hasTriggered = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _scale = Tween<double>(begin: widget.startScale, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _checkVisibility() {
    if (_hasTriggered) return;
    final renderObj = context.findRenderObject();
    if (renderObj == null || !renderObj.attached) return;
    final viewport = RenderAbstractViewport.of(renderObj);
    final offset = viewport.getOffsetToReveal(renderObj, 0.0);
    final scrollable = Scrollable.of(context);
    final scrollOffset = scrollable.position.pixels;
    final screenHeight =
        MediaQuery.sizeOf(context).height;
    final itemOffset = offset.offset - scrollOffset;

    if (itemOffset < screenHeight - widget.threshold) {
      _hasTriggered = true;
      Future.delayed(widget.delay, () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Trigger check on every build (driven by parent scroll rebuild)
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.scale(
          scale: _scale.value,
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}
