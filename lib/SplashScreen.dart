import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:auth_test/theme/premium_theme.dart';

class SplashScreen extends StatefulWidget {
  final Future<Widget> Function()? onInitComplete;

  const SplashScreen({Key? key, this.onInitComplete}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ── Main entry animation (logo + title) ──────────────────────────────────
  late final AnimationController _entryCtrl;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  // ── Pulsing glow ring ─────────────────────────────────────────────────────
  late final AnimationController _glowCtrl;
  late final Animation<double> _glowScale;
  late final Animation<double> _glowOpacity;

  // ── Tagline stagger ───────────────────────────────────────────────────────
  late final AnimationController _taglineCtrl;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;

  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();

    // Entry animation — 1600ms (was 1200ms)
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _fade = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic);
    _scale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutBack),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));

    // Pulsing glow ring — loops
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _glowScale =
        Tween<double>(begin: 1.0, end: 1.18).animate(_glowCtrl);
    _glowOpacity =
        Tween<double>(begin: 0.22, end: 0.0).animate(_glowCtrl);

    // Tagline slides in 300ms after entry starts
    _taglineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 540),
    );
    _taglineFade =
        CurvedAnimation(parent: _taglineCtrl, curve: Curves.easeOut);
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _taglineCtrl, curve: Curves.easeOutCubic));

    _runSequence();
  }

  void _runSequence() async {
    _entryCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) _taglineCtrl.forward();

    // Navigate after 2800ms total
    _navigationTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) _navigateToNextScreen();
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _entryCtrl.dispose();
    _glowCtrl.dispose();
    _taglineCtrl.dispose();
    super.dispose();
  }

  Future<void> _navigateToNextScreen() async {
    if (!mounted) return;
    Widget? destination;
    if (widget.onInitComplete != null) {
      destination = await widget.onInitComplete!.call();
    }
    if (mounted && destination != null) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => destination!,
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 600),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PremiumTheme.bg,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.05, -0.25),
            radius: 1.1,
            colors: [
              Color(0xFFFFF0E0), // warm inner glow
              Color(0xFFF7F8FC), // cool outer
            ],
            stops: [0.0, 1.0],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Pulsing glow + Logo ─────────────────────────────
                    AnimatedBuilder(
                      animation:
                          Listenable.merge([_glowCtrl, _entryCtrl]),
                      builder: (context, child) {
                        final shimmerPhase =
                            math.sin(_entryCtrl.value * math.pi)
                                .clamp(0.0, 1.0);
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Outer soft pulse ring
                            Transform.scale(
                              scale: _glowScale.value,
                              child: Opacity(
                                opacity: _glowOpacity.value,
                                child: Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: PremiumTheme.accent,
                                  ),
                                ),
                              ),
                            ),
                            // Logo circle
                            Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: PremiumTheme.accentGradient,
                                boxShadow: [
                                  BoxShadow(
                                    color: PremiumTheme.accent.withValues(
                                      alpha: 0.30 + (shimmerPhase * 0.25),
                                    ),
                                    blurRadius: 42,
                                    spreadRadius: 4,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.local_fire_department_rounded,
                                color: Colors.white,
                                size: 42,
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 32),

                    // ── Brand name ──────────────────────────────────────
                    ShaderMask(
                      shaderCallback: (bounds) =>
                          PremiumTheme.accentGradient.createShader(bounds),
                      child: Text(
                        'Deccan Crown',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 46,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                          color: Colors.white,
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ── Tagline (staggered in) ──────────────────────────
                    SlideTransition(
                      position: _taglineSlide,
                      child: FadeTransition(
                        opacity: _taglineFade,
                        child: Text(
                          'PREMIUM DELIVERY · GUNTUR',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.2,
                            color: PremiumTheme.muted,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 48),

                    // ── Loading indicator ───────────────────────────────
                    FadeTransition(
                      opacity: _taglineFade,
                      child: SizedBox(
                        width: 28,
                        height: 3,
                        child: _AnimatedLoadingBar(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thin animated loading bar — more premium than a spinner.
class _AnimatedLoadingBar extends StatefulWidget {
  @override
  State<_AnimatedLoadingBar> createState() => _AnimatedLoadingBarState();
}

class _AnimatedLoadingBarState extends State<_AnimatedLoadingBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _progress = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (_, __) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: null, // indeterminate
          backgroundColor: PremiumTheme.border,
          color: PremiumTheme.accent,
          minHeight: 3,
        ),
      ),
    );
  }
}
