import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:auth_test/theme/premium_theme.dart';

/// A premium, juice-style animated loader for Deccan Crown.
///
/// Features:
///  • Pulsing accent-glow rings
///  • Orbiting food particle dots
///  • Breathing crown icon
///  • Animated tagline with bouncing dots
///  • Staggered skeleton placeholders beneath
class DeccanCrownLoader extends StatefulWidget {
  const DeccanCrownLoader({Key? key, this.message}) : super(key: key);

  /// Optional loading message (defaults to 'Preparing your feast…').
  final String? message;

  @override
  State<DeccanCrownLoader> createState() => _DeccanCrownLoaderState();
}

class _DeccanCrownLoaderState extends State<DeccanCrownLoader>
    with TickerProviderStateMixin {
  // ── Controllers ──────────────────────────────────────────────────────────
  late final AnimationController _pulseCtrl;
  late final AnimationController _orbitCtrl;
  late final AnimationController _breatheCtrl;
  late final AnimationController _skeletonCtrl;
  late final AnimationController _dotsCtrl;
  late final AnimationController _fadeInCtrl;

  // ── Animations ───────────────────────────────────────────────────────────
  late final Animation<double> _pulseScale;
  late final Animation<double> _pulseOpacity;
  late final Animation<double> _breatheScale;
  late final Animation<double> _fadeIn;

  // Orbit particles data
  static const _particleCount = 6;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();

    // Fade in whole loader
    _fadeInCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _fadeIn = CurvedAnimation(parent: _fadeInCtrl, curve: Curves.easeOut);

    // Pulsing glow ring
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseScale = Tween<double>(begin: 1.0, end: 1.35).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _pulseOpacity = Tween<double>(begin: 0.35, end: 0.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    // Orbiting particles
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    )..repeat();

    final rng = math.Random(42);
    _particles = List.generate(_particleCount, (i) {
      return _Particle(
        angle: (2 * math.pi / _particleCount) * i,
        radius: 52 + rng.nextDouble() * 14,
        size: 4 + rng.nextDouble() * 5,
        speed: 0.7 + rng.nextDouble() * 0.6,
        color: [
          PremiumTheme.accent,
          PremiumTheme.accentStrong,
          PremiumTheme.accentSoft,
          const Color(0xFFFFB366),
          const Color(0xFFFF6B35),
          const Color(0xFFFFD700),
        ][i % 6],
      );
    });

    // Breathing icon scale
    _breatheCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _breatheScale = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _breatheCtrl, curve: Curves.easeInOut),
    );

    // Skeleton shimmer slide
    _skeletonCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    // Bouncing dots
    _dotsCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _orbitCtrl.dispose();
    _breatheCtrl.dispose();
    _skeletonCtrl.dispose();
    _dotsCtrl.dispose();
    _fadeInCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message ?? 'Preparing your feast';

    return FadeTransition(
      opacity: _fadeIn,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.of(context).padding.top + kToolbarHeight + 24,
            16,
            40,
          ),
          child: Column(
            children: [
              const SizedBox(height: 32),

              // ── Animated logo section ──────────────────────────────────
              SizedBox(
                width: 160,
                height: 160,
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _pulseCtrl,
                    _orbitCtrl,
                    _breatheCtrl,
                  ]),
                  builder: (_, __) => CustomPaint(
                    painter: _LoaderPainter(
                      pulseScale: _pulseScale.value,
                      pulseOpacity: _pulseOpacity.value,
                      orbitProgress: _orbitCtrl.value,
                      particles: _particles,
                      breatheScale: _breatheScale.value,
                    ),
                    child: Center(
                      child: Transform.scale(
                        scale: _breatheScale.value,
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            gradient: PremiumTheme.accentGradient,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: PremiumTheme.accent.withOpacity(
                                  0.3 + 0.15 * math.sin(_breatheCtrl.value * math.pi),
                                ),
                                blurRadius: 20 + 8 * math.sin(_breatheCtrl.value * math.pi),
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.restaurant_menu_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // ── Animated tagline with bouncing dots ─────────────────────
              AnimatedBuilder(
                animation: _dotsCtrl,
                builder: (_, __) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        msg,
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: PremiumTheme.text,
                        ),
                      ),
                      const SizedBox(width: 2),
                      ...List.generate(3, (i) {
                        final delay = i * 0.25;
                        final t = ((_dotsCtrl.value - delay) % 1.0).clamp(0.0, 1.0);
                        final bounce = math.sin(t * math.pi) * 4;
                        return Padding(
                          padding: const EdgeInsets.only(left: 1.5),
                          child: Transform.translate(
                            offset: Offset(0, -bounce),
                            child: Text(
                              '.',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: PremiumTheme.accent.withOpacity(0.5 + 0.5 * t),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),

              const SizedBox(height: 8),
              Text(
                'Getting the freshest items for you',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: PremiumTheme.muted,
                ),
              ),

              const SizedBox(height: 40),

              // ── Skeleton placeholders with staggered shimmer ────────────
              ..._buildSkeletonRows(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSkeletonRows() {
    return [
      _buildShimmerBar(height: 130, radius: 28),
      const SizedBox(height: 14),
      _buildShimmerBar(height: 170, radius: 28),
      const SizedBox(height: 14),
      _buildShimmerBar(height: 52, radius: 20),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: _buildShimmerBar(height: 170, radius: 20)),
        const SizedBox(width: 12),
        Expanded(child: _buildShimmerBar(height: 170, radius: 20)),
      ]),
    ];
  }

  Widget _buildShimmerBar({required double height, required double radius}) {
    return AnimatedBuilder(
      animation: _skeletonCtrl,
      builder: (_, __) {
        final shimmer = _skeletonCtrl.value;
        return Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment(-1.0 + 2.0 * shimmer, 0),
              end: Alignment(1.0 + 2.0 * shimmer, 0),
              colors: const [
                Color(0xFFEDE9E4),
                Color(0xFFF8F4EF),
                Color(0xFFFFFFFF),
                Color(0xFFF8F4EF),
                Color(0xFFEDE9E4),
              ],
              stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
            ),
          ),
        );
      },
    );
  }
}

// ── Particle data ──────────────────────────────────────────────────────────────
class _Particle {
  final double angle;
  final double radius;
  final double size;
  final double speed;
  final Color color;
  const _Particle({
    required this.angle,
    required this.radius,
    required this.size,
    required this.speed,
    required this.color,
  });
}

// ── Custom painter for the animated loader ────────────────────────────────────
class _LoaderPainter extends CustomPainter {
  final double pulseScale;
  final double pulseOpacity;
  final double orbitProgress;
  final List<_Particle> particles;
  final double breatheScale;

  const _LoaderPainter({
    required this.pulseScale,
    required this.pulseOpacity,
    required this.orbitProgress,
    required this.particles,
    required this.breatheScale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final center = Offset(cx, cy);

    // ── Pulsing glow rings ──────────────────────────────────────────────
    for (int i = 0; i < 3; i++) {
      final delay = i * 0.12;
      final s = pulseScale + delay * 0.3;
      final o = (pulseOpacity - delay * 0.1).clamp(0.0, 1.0);
      final r = 32 * s;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = PremiumTheme.accent.withOpacity(o)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8 - i * 0.4,
      );
    }

    // ── Orbiting particles ──────────────────────────────────────────────
    for (final p in particles) {
      final angle = p.angle + orbitProgress * 2 * math.pi * p.speed;
      final px = cx + math.cos(angle) * p.radius;
      final py = cy + math.sin(angle) * p.radius;

      // Glow behind particle
      canvas.drawCircle(
        Offset(px, py),
        p.size * 2.5,
        Paint()..color = p.color.withOpacity(0.15),
      );

      // Particle itself
      canvas.drawCircle(
        Offset(px, py),
        p.size,
        Paint()
          ..color = p.color.withOpacity(0.85)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
      );
    }

    // ── Faint dashed orbit ring ──────────────────────────────────────────
    final orbitPaint = Paint()
      ..color = PremiumTheme.accent.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, 58, orbitPaint);
  }

  @override
  bool shouldRepaint(_LoaderPainter old) => true;
}
