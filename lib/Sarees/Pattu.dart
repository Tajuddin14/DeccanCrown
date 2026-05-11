// ignore_for_file: unused_import

import 'package:auth_test/Cart/SareeCartPage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:math' as math;

// ══════════════════════════════════════════════════════════════════════════════
// DESIGN TOKENS
// ══════════════════════════════════════════════════════════════════════════════
class _C {
  static const crimson     = Color(0xFF9B1B3B);
  static const crimsonDeep = Color(0xFF6D0E28);
  static const rose        = Color(0xFFD4526E);
  static const gold        = Color(0xFFCE9B3A);
  static const goldLight   = Color(0xFFEDD08A);
  static const goldDim     = Color(0xFF8A6520);
  static const obsidian    = Color(0xFF0D0608);
  // Ramadan night sky
  static const nightDeep   = Color(0xFF0F0A1E);
  static const nightMid    = Color(0xFF1C1033);
  static const nightLight  = Color(0xFF2A1848);
  // Warm sand (replaces white/cream)
  static const sand        = Color(0xFFFDF3E3);
  static const sandMid     = Color(0xFFF5E6C8);
  static const sandDeep    = Color(0xFFF0D9A8);
  static const parchment   = Color(0xFFFAF0DC);
  // Ink
  static const inkDark     = Color(0xFF1C0A12);
  static const inkMid      = Color(0xFF5C3D4A);
  static const inkLight    = Color(0xFFAA8A95);
  // Status
  static const success     = Color(0xFF00B894);
  static const error       = Color(0xFFD63031);
}

const _kRoyal = LinearGradient(
  colors: [_C.crimsonDeep, _C.crimson, _C.rose],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);
const _kGolden = LinearGradient(
  colors: [_C.goldDim, _C.gold, _C.goldLight],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);
const _kNight = LinearGradient(
  colors: [_C.nightDeep, _C.nightMid, _C.nightLight],
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
);
const _kSand = LinearGradient(
  colors: [_C.sand, _C.sandMid],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

// ── Diamond lattice painter ───────────────────────────────────────────────────
class _DiamondPainter extends CustomPainter {
  final Color color;
  final double opacity;
  const _DiamondPainter({required this.color, required this.opacity});
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    const s = 44.0;
    for (double x = 0; x < size.width + s; x += s)
      for (double y = 0; y < size.height + s; y += s) {
        final path = Path()
          ..moveTo(x, y - s * .5)
          ..lineTo(x + s * .5, y)
          ..lineTo(x, y + s * .5)
          ..lineTo(x - s * .5, y)
          ..close();
        canvas.drawPath(path, p);
      }
  }
  @override
  bool shouldRepaint(_) => false;
}

// ── Mughal arc painter ────────────────────────────────────────────────────────
class _ArcPainter extends CustomPainter {
  final Color color;
  const _ArcPainter({this.color = _C.gold});
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withOpacity(0.13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (int i = 1; i <= 6; i++)
      canvas.drawArc(
          Rect.fromCenter(center: Offset(size.width, 0), width: i * 78.0, height: i * 78.0),
          math.pi / 2, math.pi / 2, false, p);
    for (int i = 1; i <= 4; i++)
      canvas.drawArc(
          Rect.fromCenter(center: Offset(0, size.height), width: i * 62.0, height: i * 62.0),
          -math.pi / 2, math.pi / 2, false, p);
  }
  @override
  bool shouldRepaint(_) => false;
}

// ── Stars painter ─────────────────────────────────────────────────────────────
class _StarData {
  final double x, y, size, phase, brightness;
  const _StarData(this.x, this.y, this.size, this.phase, this.brightness);
}

final _kStars = List.generate(45, (i) {
  final r = math.Random(i * 7 + 13);
  return _StarData(r.nextDouble(), r.nextDouble() * 0.65,
      0.5 + r.nextDouble() * 1.3, r.nextDouble(), 0.4 + r.nextDouble() * 0.6);
});

class _StarsPainter extends CustomPainter {
  final double twinkle;
  final List<_StarData> stars;
  const _StarsPainter({required this.twinkle, required this.stars});
  @override
  void paint(Canvas canvas, Size size) {
    for (final s in stars) {
      final phase = (twinkle + s.phase) % 1.0;
      final opacity = 0.2 + 0.55 * math.sin(phase * 2 * math.pi).abs();
      canvas.drawCircle(
        Offset(s.x * size.width, s.y * size.height),
        s.size,
        Paint()..color = _C.goldLight.withOpacity(opacity * s.brightness),
      );
    }
  }
  @override
  bool shouldRepaint(_StarsPainter old) => old.twinkle != twinkle;
}

// ── Crescent moon painter ─────────────────────────────────────────────────────
class _CrescentPainter extends CustomPainter {
  final double opacity;
  const _CrescentPainter({required this.opacity});
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width * 0.44;
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawCircle(Offset(cx, cy), r,
        Paint()..color = _C.goldLight.withOpacity(opacity));
    canvas.drawCircle(Offset(cx + r * 0.4, cy - r * 0.08), r * 0.8,
        Paint()..color = const Color(0xFF000000)..blendMode = BlendMode.clear);
    canvas.restore();
    // Glow
    canvas.drawCircle(Offset(cx, cy), r * 1.3,
        Paint()..color = _C.gold.withOpacity(opacity * 0.15)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
  }
  @override
  bool shouldRepaint(_CrescentPainter old) => old.opacity != opacity;
}

// ── Lantern painter ───────────────────────────────────────────────────────────
class _LanternPainter extends CustomPainter {
  final double glow;
  final Color color;
  const _LanternPainter({required this.glow, required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final h  = size.height;
    final w  = size.width;
    final cy = h * 0.5;

    // Outer glow
    canvas.drawCircle(Offset(cx, cy), w * 0.95,
        Paint()..shader = RadialGradient(colors: [
          color.withOpacity(0.28 * glow), Colors.transparent,
        ]).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.95)));

    // String top
    canvas.drawLine(Offset(cx, 0), Offset(cx, h * 0.07),
        Paint()..color = _C.gold.withOpacity(0.7)..strokeWidth = 0.8..style = PaintingStyle.stroke);

    // Cap
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.13, h * 0.06, w * 0.26, h * 0.09), const Radius.circular(3)),
        Paint()..color = _C.gold.withOpacity(0.9));

    // Body shape
    final body = Path()
      ..moveTo(cx, h * 0.15)
      ..lineTo(cx + w * 0.42, h * 0.26)
      ..lineTo(cx + w * 0.46, h * 0.76)
      ..lineTo(cx, h * 0.88)
      ..lineTo(cx - w * 0.46, h * 0.76)
      ..lineTo(cx - w * 0.42, h * 0.26)
      ..close();

    canvas.drawPath(body, Paint()..color = color.withOpacity(0.82));
    canvas.drawPath(body, Paint()
      ..color = _C.gold.withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0);

    // Horizontal lines
    final lp = Paint()..color = _C.gold.withOpacity(0.22)..strokeWidth = 0.5..style = PaintingStyle.stroke;
    for (int i = 1; i <= 4; i++) {
      final y = h * 0.26 + (h * 0.5) * i / 5;
      canvas.drawLine(Offset(cx - w * 0.4, y), Offset(cx + w * 0.4, y), lp);
    }
    canvas.drawLine(Offset(cx, h * 0.26), Offset(cx, h * 0.76), lp);

    // Inner light
    canvas.drawCircle(Offset(cx, cy), w * 0.28,
        Paint()..shader = RadialGradient(colors: [
          Colors.white.withOpacity(0.45 * glow),
          color.withOpacity(0.25 * glow),
          Colors.transparent,
        ]).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.28)));

    // Tassel
    canvas.drawLine(Offset(cx, h * 0.88), Offset(cx, h),
        Paint()..color = _C.gold.withOpacity(0.6)..strokeWidth = 0.8..style = PaintingStyle.stroke);
  }
  @override
  bool shouldRepaint(_LanternPainter old) => old.glow != glow;
}

// ── Floating lantern widget ───────────────────────────────────────────────────
class _FloatingLantern extends StatelessWidget {
  final AnimationController swayCtrl, glowCtrl;
  final double size, left, top, swayPhase, swayAmp;
  final Color color;
  const _FloatingLantern({
    required this.swayCtrl, required this.glowCtrl,
    required this.size, required this.left, required this.top,
    required this.color, this.swayPhase = 0.0, this.swayAmp = 5.0,
  });
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([swayCtrl, glowCtrl]),
    builder: (_, __) {
      final sway = math.sin((swayCtrl.value + swayPhase) * 2 * math.pi) * swayAmp;
      final glow = 0.55 + 0.45 * math.sin(glowCtrl.value * 2 * math.pi);
      return Positioned(
        left: left + sway, top: top,
        child: SizedBox(
          width: size, height: size * 1.65,
          child: CustomPaint(painter: _LanternPainter(glow: glow, color: color)),
        ),
      );
    },
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// PATTU LIST PAGE
// ══════════════════════════════════════════════════════════════════════════════
class Pattu extends StatefulWidget {
  @override
  State<Pattu> createState() => _PattuState();
}

class _PattuState extends State<Pattu> with TickerProviderStateMixin {
  final _col = FirebaseFirestore.instance.collection('pattu');

  String? userPhone;
  bool _loading = true;
  bool isLoggedIn = false;
  String _query = '';
  final _searchCtrl = TextEditingController();

  late AnimationController _shimmer;
  late AnimationController _enter;
  late AnimationController _sway;
  late AnimationController _glow;
  late AnimationController _twinkle;
  late AnimationController _crescent;

  late Animation<double> _heroFade;
  late Animation<Offset> _heroSlide;
  late Animation<double> _bodyFade;
  late Animation<Offset> _bodySlide;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => setState(() => _query = _searchCtrl.text));
    _loadPhone();

    _shimmer  = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
    _enter    = AnimationController(vsync: this, duration: const Duration(milliseconds: 950));
    _sway     = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    _glow     = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
    _twinkle  = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _crescent = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();

    _heroFade  = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _enter, curve: const Interval(0.0, 0.5, curve: Curves.easeOut)));
    _heroSlide = Tween<Offset>(begin: const Offset(0, -.12), end: Offset.zero).animate(
        CurvedAnimation(parent: _enter, curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic)));
    _bodyFade  = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _enter, curve: const Interval(0.35, 1.0, curve: Curves.easeOut)));
    _bodySlide = Tween<Offset>(begin: const Offset(0, .1), end: Offset.zero).animate(
        CurvedAnimation(parent: _enter, curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic)));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _shimmer.dispose(); _enter.dispose();
    _sway.dispose(); _glow.dispose(); _twinkle.dispose(); _crescent.dispose();
    super.dispose();
  }

  Future<void> _loadPhone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final phone = prefs.getString('userPhone');
      setState(() {
        if (phone != null && phone.isNotEmpty) {
          userPhone = phone.replaceAll(RegExp(r'[^\w]'), '');
          if (userPhone!.startsWith('91') && userPhone!.length > 10)
            userPhone = userPhone!.substring(2);
          isLoggedIn = true;
        }
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
    _enter.forward();
  }

  void _goCart() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => SareeCartPage(isLoggedIn: isLoggedIn)));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    if (_loading) return _loadingScreen();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: _kNight),
        child: Stack(children: [
          // ── Twinkling stars ──
          Positioned.fill(child: AnimatedBuilder(
            animation: _twinkle,
            builder: (_, __) => CustomPaint(
                painter: _StarsPainter(twinkle: _twinkle.value, stars: _kStars)),
          )),

          // ── Ramadan lanterns ──
          _FloatingLantern(swayCtrl: _sway, glowCtrl: _glow,
              size: 30, left: 14, top: 55,
              color: const Color(0xFFD4821A), swayPhase: 0.0, swayAmp: 5),
          _FloatingLantern(swayCtrl: _sway, glowCtrl: _glow,
              size: 22, left: size.width - 52, top: 72,
              color: const Color(0xFF9B1B3B), swayPhase: 0.35, swayAmp: 4),
          _FloatingLantern(swayCtrl: _sway, glowCtrl: _glow,
              size: 18, left: size.width * 0.48, top: 44,
              color: const Color(0xFF5B2D8E), swayPhase: 0.65, swayAmp: 6),

          // ── Crescent moon ──
          Positioned(
            top: 42, right: 68,
            child: AnimatedBuilder(
              animation: _crescent,
              builder: (_, __) {
                final op = 0.5 + 0.28 * math.sin(_crescent.value * 2 * math.pi);
                return SizedBox(width: 28, height: 28,
                    child: CustomPaint(painter: _CrescentPainter(opacity: op)));
              },
            ),
          ),

          // ── Main scrollable content ──
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: FadeTransition(opacity: _heroFade,
                    child: SlideTransition(position: _heroSlide, child: _buildHero(size))),
              ),
              SliverToBoxAdapter(
                child: FadeTransition(opacity: _bodyFade,
                    child: SlideTransition(position: _bodySlide, child: _buildSearchSection())),
              ),
              _buildProductSliver(),
            ],
          ),

          // ── Floating cart pill ──
          Positioned(
            bottom: 24, right: 20,
            child: FadeTransition(opacity: _bodyFade,
                child: _CartPill(onTap: _goCart, shimmer: _shimmer)),
          ),
        ]),
      ),
    );
  }

  Widget _buildHero(Size size) {
    return Container(
      color: Colors.transparent,
      child: Stack(children: [
        Positioned.fill(child:
        CustomPaint(painter: _DiamondPainter(color: _C.gold, opacity: 0.04))),
        SafeArea(bottom: false, child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            child: Row(children: [
              _GlassButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Deccan Crown', style: GoogleFonts.lato(
                    fontSize: 9, color: _C.gold, fontWeight: FontWeight.w900, letterSpacing: 2.5)),
                Text('Beverages', style: GoogleFonts.cormorantGaramond(
                    fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white, height: 1.0)),
              ])),
              AnimatedBuilder(
                animation: _shimmer,
                builder: (_, child) => _GlassButton(
                  icon: Icons.shopping_bag_outlined, onTap: _goCart, badgeDot: isLoggedIn,
                  glowColor: _C.gold.withOpacity(.15 + .08 * math.sin(_shimmer.value * 2 * math.pi)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(children: [
              Container(width: 24, height: .5, color: _C.gold.withOpacity(.45)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: Text('✦', style: TextStyle(color: _C.gold.withOpacity(.6), fontSize: 9))),
              Expanded(child: Container(height: .5, color: _C.gold.withOpacity(.2))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 22),
            child: Row(children: [
              _statChip(Icons.local_drink_outlined, 'Fresh Daily'),
              const SizedBox(width: 10),
              _statChip(Icons.delivery_dining_outlined, 'Free Delivery'),
              const SizedBox(width: 10),
              _statChip(Icons.star_rounded, 'Premium'),
            ]),
          ),
        ])),
      ]),
    );
  }

  Widget _statChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(.07),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _C.gold.withOpacity(.2)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: _C.goldLight, size: 12),
      const SizedBox(width: 5),
      Text(label, style: GoogleFonts.lato(
          fontSize: 10, color: Colors.white.withOpacity(.8), fontWeight: FontWeight.w600)),
    ]),
  );

  Widget _buildSearchSection() {
    return Container(
      decoration: const BoxDecoration(
        // Deep night purple — seamlessly continues the night sky from the hero
        gradient: LinearGradient(
          colors: [Color(0xFF1C1033), Color(0xFF2A1848), Color(0xFF1C1033)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Stack(children: [
        Positioned.fill(child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: CustomPaint(painter: _ArcPainter(color: _C.gold)),
        )),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
          child: Column(children: [
            // Search bar — glassy dark look
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _C.gold.withOpacity(.28)),
                boxShadow: [BoxShadow(
                    color: _C.gold.withOpacity(.08), blurRadius: 16, offset: const Offset(0, 5))],
              ),
              child: TextField(
                controller: _searchCtrl,
                style: GoogleFonts.lato(fontSize: 15, color: Colors.white, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: 'Search drinks…',
                  hintStyle: GoogleFonts.lato(color: Colors.white.withOpacity(.4), fontSize: 14),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 10),
                    child: Icon(Icons.search_rounded, color: _C.goldLight.withOpacity(.8), size: 20),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                  suffixIcon: _query.isNotEmpty
                      ? GestureDetector(
                      onTap: _searchCtrl.clear,
                      child: Container(
                        margin: const EdgeInsets.only(right: 10),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(.1), shape: BoxShape.circle),
                        child: Icon(Icons.close_rounded, color: Colors.white.withOpacity(.6), size: 14),
                      ))
                      : null,
                  filled: true, fillColor: Colors.transparent,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                ),
              ),
            ),

            if (!isLoggedIn) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_C.gold.withOpacity(.12), _C.gold.withOpacity(.04)]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _C.gold.withOpacity(.28)),
                ),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(gradient: _kGolden, shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: _C.gold.withOpacity(.3), blurRadius: 8)]),
                    child: const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 15),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Sign in to order', style: GoogleFonts.lato(
                        fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
                    Text('Add to cart & track your orders', style: GoogleFonts.lato(
                        fontSize: 11, color: Colors.white.withOpacity(.55))),
                  ])),
                  Icon(Icons.chevron_right_rounded, color: _C.goldLight.withOpacity(.8), size: 18),
                ]),
              ),
            ],

            const SizedBox(height: 10),

            Row(children: [
              Container(width: 3, height: 18,
                  decoration: BoxDecoration(gradient: _kRoyal, borderRadius: BorderRadius.circular(10))),
              const SizedBox(width: 9),
              Text('Our Drinks', style: GoogleFonts.cormorantGaramond(
                  fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
              const Spacer(),
              Text('Swipe to browse', style: GoogleFonts.lato(
                  fontSize: 10, color: Colors.white.withOpacity(.45), fontStyle: FontStyle.italic)),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _buildProductSliver() {
    return StreamBuilder<QuerySnapshot>(
      stream: _col.snapshots(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting)
          return SliverFillRemaining(child: Container(
            decoration: const BoxDecoration(gradient: _kSand),
            child: _centerLoader(),
          ));
        if (snap.hasError)
          return SliverFillRemaining(child: _stateView(
              Icons.error_outline_rounded, _C.error, 'Something went wrong', 'Please try again later'));
        if (!snap.hasData || snap.data!.docs.isEmpty)
          return SliverFillRemaining(child: _stateView(
              Icons.local_drink_outlined, _C.inkLight, 'No drinks available', 'Check back soon'));

        final docs = snap.data!.docs;
        final filtered = _query.isEmpty
            ? docs
            : docs.where((d) => d['name'].toString().toLowerCase()
            .contains(_query.toLowerCase())).toList();

        if (filtered.isEmpty)
          return SliverFillRemaining(child: _stateView(
              Icons.search_off_rounded, _C.inkLight,
              'No results for "$_query"', 'Try different keywords',
              action: 'Clear', onAction: _searchCtrl.clear));

        return SliverMainAxisGroup(slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.48,
                crossAxisSpacing: 14,
                mainAxisSpacing: 18,
              ),
              delegate: SliverChildBuilderDelegate((ctx, i) {
                final doc  = filtered[i];
                final data = doc.data() as Map<String, dynamic>;
                final imgs = data.containsKey('image_urls') && data['image_urls'] != null
                    ? List<String>.from(data['image_urls'])
                    : (data.containsKey('imageUrl') && data['imageUrl'] != null
                    ? [data['imageUrl'] as String]
                    : <String>[]);
                return _PattuCard(
                  key: ValueKey(doc.id),
                  images: imgs, name: doc['name'] ?? '',
                  price: (doc['price'] ?? 0).toString(),
                  serial: 'pattu_${doc.id}',
                  details: doc['description'] ?? '',
                  phone: userPhone, loggedIn: isLoggedIn, index: i,
                );
              }, childCount: filtered.length),
            ),
          ),
        ]);
      },
    );
  }

  Widget _loadingScreen() => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: _kNight),
      child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: _kRoyal, shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: _C.crimson.withOpacity(.4), blurRadius: 24)]),
          child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
        ),
        const SizedBox(height: 22),
        Text('Preparing your drinks…', style: GoogleFonts.cormorantGaramond(
            fontSize: 18, fontWeight: FontWeight.w700, color: _C.goldLight)),
      ])),
    ),
  );

  Widget _centerLoader() => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    const CircularProgressIndicator(color: _C.crimson, strokeWidth: 2.5),
    const SizedBox(height: 16),
    Text('Loading drinks…', style: GoogleFonts.lato(fontSize: 13, color: _C.inkMid)),
  ]));

  Widget _stateView(IconData icon, Color col, String title, String sub,
      {String? action, VoidCallback? onAction}) =>
      Container(decoration: const BoxDecoration(gradient: _kSand),
        child: Center(child: Padding(padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: col.withOpacity(.08), shape: BoxShape.circle),
                child: Icon(icon, size: 44, color: col)),
            const SizedBox(height: 20),
            Text(title, style: GoogleFonts.cormorantGaramond(
                fontSize: 20, fontWeight: FontWeight.w700, color: _C.inkDark), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(sub, style: GoogleFonts.lato(fontSize: 13, color: _C.inkMid), textAlign: TextAlign.center),
            if (action != null && onAction != null) ...[
              const SizedBox(height: 24),
              GestureDetector(onTap: onAction, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                decoration: BoxDecoration(gradient: _kRoyal, borderRadius: BorderRadius.circular(30),
                    boxShadow: [BoxShadow(color: _C.crimson.withOpacity(.3), blurRadius: 12, offset: const Offset(0, 4))]),
                child: Text(action, style: GoogleFonts.lato(fontWeight: FontWeight.w800, fontSize: 13, color: Colors.white)),
              )),
            ],
          ]),
        )),
      );
}

// ── Glass nav button ──────────────────────────────────────────────────────────
class _GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool badgeDot;
  final Color? glowColor;
  const _GlassButton({required this.icon, required this.onTap,
    this.badgeDot = false, this.glowColor});
  @override
  Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: glowColor ?? Colors.white.withOpacity(.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(.1)),
        boxShadow: glowColor != null ? [BoxShadow(color: _C.gold.withOpacity(.15), blurRadius: 12)] : [],
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Icon(icon, color: Colors.white, size: 18),
        if (badgeDot)
          Positioned(top: -3, right: -3, child: Container(width: 7, height: 7,
              decoration: const BoxDecoration(color: _C.gold, shape: BoxShape.circle))),
      ]),
    ),
  );
}

// ── Floating cart pill ────────────────────────────────────────────────────────
class _CartPill extends StatelessWidget {
  final VoidCallback onTap;
  final AnimationController shimmer;
  const _CartPill({required this.onTap, required this.shimmer});
  @override
  Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: AnimatedBuilder(
      animation: shimmer,
      builder: (_, child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(
          gradient: _kRoyal, borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(
            color: _C.crimson.withOpacity(.38 + .08 * math.sin(shimmer.value * 2 * math.pi)),
            blurRadius: 18 + 6 * math.sin(shimmer.value * 2 * math.pi),
            offset: const Offset(0, 6),
          )],
        ),
        child: child,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 18),
        const SizedBox(width: 8),
        Text('View Cart', style: GoogleFonts.lato(
            color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
      ]),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// PRODUCT CARD
// ══════════════════════════════════════════════════════════════════════════════
class _PattuCard extends StatefulWidget {
  final List<String> images;
  final String name, price, serial, details;
  final String? phone;
  final bool loggedIn;
  final int index;
  const _PattuCard({Key? key,
    required this.images, required this.name, required this.price,
    required this.serial, required this.details,
    required this.phone, required this.loggedIn, required this.index,
  }) : super(key: key);
  @override
  State<_PattuCard> createState() => _PattuCardState();
}

class _PattuCardState extends State<_PattuCard> with TickerProviderStateMixin {
  final _pg = PageController();
  bool _inCart = false;
  int _page = 0;
  late AnimationController _press;
  late Animation<double> _pressAnim;
  late AnimationController _cartAnim;
  late Animation<double> _cartScale;

  @override
  void initState() {
    super.initState();
    if (widget.loggedIn) _checkCart();
    _pg.addListener(() { final n = _pg.page!.round(); if (_page != n) setState(() => _page = n); });
    _press = AnimationController(vsync: this, duration: const Duration(milliseconds: 120));
    _pressAnim = Tween<double>(begin: 1.0, end: .96).animate(
        CurvedAnimation(parent: _press, curve: Curves.easeInOut));
    _cartAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _cartScale = Tween<double>(begin: 1.0, end: 1.3).chain(
        TweenSequence([TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 50),
          TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 50)]))
        .animate(CurvedAnimation(parent: _cartAnim, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _pg.dispose(); _press.dispose(); _cartAnim.dispose(); super.dispose(); }

  Future<void> _checkCart() async {
    if (widget.phone == null) return;
    try {
      final d = await FirebaseFirestore.instance
          .collection('users').doc(widget.phone)
          .collection('cart').doc(widget.serial).get();
      if (mounted) setState(() => _inCart = d.exists);
    } catch (_) {}
  }

  void _toggle() async {
    if (!widget.loggedIn) { _snack('Please sign in to add items to cart', isErr: true); return; }
    HapticFeedback.lightImpact();
    _cartAnim.forward(from: 0);
    final ref = FirebaseFirestore.instance
        .collection('users').doc(widget.phone)
        .collection('cart').doc(widget.serial);
    try {
      if (_inCart) {
        await ref.delete();
        setState(() => _inCart = false);
        _snack('Removed from cart', isErr: true);
      } else {
        final d = await ref.get();
        if (d.exists) {
          await ref.update({'quantity': FieldValue.increment(1)});
        } else {
          await ref.set({
            'itemId': widget.serial, 'id': widget.serial, 'name': widget.name,
            'price': double.tryParse(widget.price) ?? 0.0,
            'cost': double.tryParse(widget.price) ?? 0.0,
            'quantity': 1,
            'imageUrl': widget.images.isNotEmpty ? widget.images[0] : '',
            'image_urls': widget.images, 'description': widget.details, 'source': 'pattu',
            'addedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        setState(() => _inCart = true);
        _snack('Added to cart!');
      }
    } catch (_) {}
  }

  void _snack(String msg, {bool isErr = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          Icon(isErr ? Icons.remove_circle_outline : Icons.check_circle_outline, color: Colors.white, size: 15),
          const SizedBox(width: 9),
          Text(msg, style: GoogleFonts.lato(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
        backgroundColor: isErr ? _C.error : _C.success,
        behavior: SnackBarBehavior.floating, margin: const EdgeInsets.all(14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 2),
      ));

  void _open() => Navigator.push(context, MaterialPageRoute(
      builder: (_) => PattuDetailScreen(
        productImages: widget.images, productName: widget.name,
        productCost: widget.price, serialNumber: widget.serial,
        userPhoneNumber: widget.phone, isLoggedIn: widget.loggedIn,
        productDetails: widget.details, isInCart: _inCart,
        onCartChanged: (v) => setState(() => _inCart = v),
      )));

  @override
  Widget build(BuildContext ctx) {
    return GestureDetector(
      onTapDown: (_) => _press.forward(),
      onTapUp:   (_) { _press.reverse(); _open(); },
      onTapCancel: () => _press.reverse(),
      child: ScaleTransition(
        scale: _pressAnim,
        child: Container(
          decoration: BoxDecoration(
            // Warm sand card
            gradient: const LinearGradient(
              colors: [_C.sand, _C.sandMid],
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _C.gold.withOpacity(.2)),
            boxShadow: [
              BoxShadow(color: _C.gold.withOpacity(.14), blurRadius: 18, offset: const Offset(0, 7)),
              BoxShadow(color: _C.crimson.withOpacity(.06), blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Column(children: [
              Expanded(flex: 58, child: Stack(children: [
                widget.images.isNotEmpty
                    ? PageView.builder(
                  controller: _pg, itemCount: widget.images.length,
                  itemBuilder: (_, i) => Hero(
                    tag: '${widget.serial}_img_$i',
                    child: CachedNetworkImage(imageUrl: widget.images[i],
                        fit: BoxFit.cover, width: double.infinity,
                        placeholder: (_, __) => _imgPlaceholder(),
                        errorWidget: (_, __, ___) => _imgPlaceholder()),
                  ),
                ) : _imgPlaceholder(),

                Positioned(top: 0, left: 0, right: 0,
                    child: Container(height: 3, decoration: const BoxDecoration(gradient: _kRoyal))),
                Positioned(bottom: 0, left: 0, right: 0,
                    child: Container(height: 70, decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.bottomCenter, end: Alignment.topCenter,
                          colors: [Colors.black.withOpacity(.5), Colors.transparent]),
                    ))),

                if (widget.images.length > 1)
                  Positioned(bottom: 9, left: 0, right: 0,
                      child: Center(child: SmoothPageIndicator(
                        controller: _pg, count: widget.images.length,
                        effect: ExpandingDotsEffect(dotHeight: 4, dotWidth: 4, spacing: 3,
                            activeDotColor: _C.goldLight, dotColor: Colors.white.withOpacity(.35)),
                      ))),

                Positioned(top: 10, right: 10,
                    child: ScaleTransition(scale: _cartScale, child: GestureDetector(
                      onTap: _toggle,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: _inCart ? _kRoyal : null,
                          color: _inCart ? null : Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(
                              color: (_inCart ? _C.crimson : Colors.black).withOpacity(.18),
                              blurRadius: 8, offset: const Offset(0, 2))],
                        ),
                        child: Icon(_inCart ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined,
                            color: _inCart ? Colors.white : _C.crimson, size: 16),
                      ),
                    ))),

                if (widget.index < 3)
                  Positioned(top: 10, left: 10, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(gradient: _kGolden, borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: _C.gold.withOpacity(.4), blurRadius: 6)]),
                    child: Text('NEW', style: GoogleFonts.lato(
                        fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1)),
                  )),
              ])),

              // ── Card info — warm sand ──────────────────────────────
              Expanded(flex: 42, child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_C.sandMid, _C.sandDeep],
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.name, style: GoogleFonts.cormorantGaramond(
                      fontSize: 15, fontWeight: FontWeight.w700, color: _C.inkDark, height: 1.2),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (widget.details.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(widget.details, style: GoogleFonts.lato(
                        fontSize: 10, color: _C.inkMid, height: 1.3),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                  const Spacer(),
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('₹', style: GoogleFonts.lato(
                        fontSize: 11, fontWeight: FontWeight.w700, color: _C.goldDim)),
                    Text(widget.price, style: GoogleFonts.cormorantGaramond(
                        fontSize: 20, fontWeight: FontWeight.w700, color: _C.crimson)),
                    const Spacer(),
                    if (_inCart)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(color: _C.success.withOpacity(.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _C.success.withOpacity(.3))),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.check_rounded, color: _C.success, size: 10),
                          const SizedBox(width: 3),
                          Text('Added', style: GoogleFonts.lato(
                              fontSize: 9, color: _C.success, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                  ]),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(gradient: _kRoyal,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(
                          color: _C.crimson.withOpacity(.25), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: Center(child: Text('View Details', style: GoogleFonts.lato(
                        fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: .5))),
                  ),
                ]),
              )),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
    color: _C.sandMid,
    child: const Center(child: Text('🥤', style: TextStyle(fontSize: 40))),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// DETAIL SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class PattuDetailScreen extends StatefulWidget {
  final List<String> productImages;
  final String productName, productCost, serialNumber;
  final String? userPhoneNumber;
  final bool isLoggedIn;
  final String productDetails;
  final bool isInCart;
  final Function(bool) onCartChanged;

  const PattuDetailScreen({
    required this.productImages, required this.productName,
    required this.productCost, required this.serialNumber,
    required this.userPhoneNumber, required this.isLoggedIn,
    required this.productDetails, required this.isInCart,
    required this.onCartChanged,
  });

  @override
  _PattuDetailScreenState createState() => _PattuDetailScreenState();
}

class _PattuDetailScreenState extends State<PattuDetailScreen>
    with TickerProviderStateMixin {
  final _pg = PageController();
  int _page = 0;
  bool _inCart = false;
  int _qty = 1;

  late AnimationController _panel, _shimmer, _sway, _glow, _twinkle, _crescent;
  late Animation<double> _panelFade;
  late Animation<Offset> _panelSlide;

  @override
  void initState() {
    super.initState();
    _inCart = widget.isInCart;
    _pg.addListener(() { final n = _pg.page!.round(); if (_page != n) setState(() => _page = n); });

    _shimmer  = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
    _sway     = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    _glow     = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
    _twinkle  = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _crescent = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();

    _panel = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _panelFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _panel, curve: const Interval(.15, 1.0, curve: Curves.easeOut)));
    _panelSlide = Tween<Offset>(begin: const Offset(0, .18), end: Offset.zero).animate(
        CurvedAnimation(parent: _panel, curve: const Interval(.15, 1.0, curve: Curves.easeOutCubic)));
    _panel.forward();

    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  }

  @override
  void dispose() {
    _pg.dispose(); _panel.dispose(); _shimmer.dispose();
    _sway.dispose(); _glow.dispose(); _twinkle.dispose(); _crescent.dispose();
    super.dispose();
  }

  void _toggle() async {
    if (!widget.isLoggedIn) { _snack('Please sign in to add to cart', isErr: true); return; }
    HapticFeedback.lightImpact();
    final ref = FirebaseFirestore.instance
        .collection('users').doc(widget.userPhoneNumber)
        .collection('cart').doc(widget.serialNumber);
    try {
      if (_inCart) {
        await ref.delete();
        setState(() => _inCart = false); widget.onCartChanged(false);
        _snack('Removed from cart', isErr: true);
      } else {
        final d = await ref.get();
        if (d.exists) {
          await ref.update({'quantity': FieldValue.increment(_qty)});
        } else {
          await ref.set({
            'itemId': widget.serialNumber, 'id': widget.serialNumber, 'name': widget.productName,
            'price': double.tryParse(widget.productCost) ?? 0.0,
            'cost': double.tryParse(widget.productCost) ?? 0.0,
            'quantity': _qty,
            'imageUrl': widget.productImages.isNotEmpty ? widget.productImages[0] : '',
            'image_urls': widget.productImages, 'description': widget.productDetails, 'source': 'pattu',
            'addedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        setState(() => _inCart = true); widget.onCartChanged(true);
        _snack('Added to cart!');
      }
    } catch (_) {}
  }

  void _snack(String msg, {bool isErr = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          Icon(isErr ? Icons.remove_circle_outline : Icons.check_circle_outline, color: Colors.white, size: 15),
          const SizedBox(width: 9),
          Text(msg, style: GoogleFonts.lato(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
        backgroundColor: isErr ? _C.error : _C.success,
        behavior: SnackBarBehavior.floating, margin: const EdgeInsets.all(14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 2),
      ));

  @override
  Widget build(BuildContext ctx) {
    final size = MediaQuery.of(ctx).size;
    final imgH = size.height * 0.50;
    final unit  = double.tryParse(widget.productCost) ?? 0.0;
    final total = unit * _qty;

    return Scaffold(
      backgroundColor: _C.nightDeep,
      extendBodyBehindAppBar: true,
      body: Stack(children: [
        // Night sky
        Positioned.fill(child: Container(decoration: const BoxDecoration(gradient: _kNight))),

        // Stars
        Positioned(top: 0, left: 0, right: 0, height: imgH,
            child: AnimatedBuilder(animation: _twinkle,
                builder: (_, __) => CustomPaint(
                    painter: _StarsPainter(twinkle: _twinkle.value, stars: _kStars)))),

        // Crescent
        Positioned(top: 52, right: 76, child: AnimatedBuilder(
          animation: _crescent,
          builder: (_, __) {
            final op = 0.5 + 0.28 * math.sin(_crescent.value * 2 * math.pi);
            return SizedBox(width: 30, height: 30,
                child: CustomPaint(painter: _CrescentPainter(opacity: op)));
          },
        )),

        // Lanterns on detail screen
        _FloatingLantern(swayCtrl: _sway, glowCtrl: _glow,
            size: 22, left: 16, top: imgH * 0.22,
            color: const Color(0xFFD4821A), swayPhase: 0.1, swayAmp: 4),
        _FloatingLantern(swayCtrl: _sway, glowCtrl: _glow,
            size: 18, left: size.width - 48, top: imgH * 0.3,
            color: const Color(0xFF9B1B3B), swayPhase: 0.55, swayAmp: 5),

        // Hero image
        SizedBox(height: imgH, child: Stack(children: [
          PageView.builder(
            controller: _pg,
            itemCount: widget.productImages.isNotEmpty ? widget.productImages.length : 1,
            itemBuilder: (_, i) {
              if (widget.productImages.isEmpty)
                return Container(color: _C.sandMid,
                    child: const Center(child: Text('🥤', style: TextStyle(fontSize: 80))));
              return Hero(tag: '${widget.serialNumber}_img_$i',
                child: CachedNetworkImage(imageUrl: widget.productImages[i],
                    fit: BoxFit.cover, width: double.infinity,
                    placeholder: (_, __) => Container(color: _C.sandMid,
                        child: const Center(child: CircularProgressIndicator(color: _C.crimson, strokeWidth: 2.5))),
                    errorWidget: (_, __, ___) => Container(color: _C.sandMid,
                        child: const Center(child: Text('🥤', style: TextStyle(fontSize: 80))))),
              );
            },
          ),
          // Bottom blend into sand panel
          Positioned(bottom: 0, left: 0, right: 0, child: Container(height: 200,
              decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.bottomCenter, end: Alignment.topCenter,
                colors: [_C.sand, _C.sand.withOpacity(.0)],
              )))),
          Positioned(top: 0, left: 0, right: 0, child: Container(height: 160,
              decoration: BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(.55), Colors.transparent])))),
          if (widget.productImages.length > 1)
            Positioned(bottom: 90, left: 0, right: 0,
                child: Center(child: SmoothPageIndicator(controller: _pg,
                    count: widget.productImages.length,
                    effect: ExpandingDotsEffect(dotHeight: 6, dotWidth: 6, spacing: 5,
                        activeDotColor: _C.goldLight, dotColor: Colors.white.withOpacity(.3))))),
          Positioned(bottom: 60, left: 20, child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _C.gold.withOpacity(.3))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('🥤', style: TextStyle(fontSize: 12)),
              const SizedBox(width: 6),
              Text('Sharbat', style: GoogleFonts.lato(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
          )),
          if (widget.productImages.length > 1)
            Positioned(bottom: 60, right: 20, child: SafeArea(bottom: false, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.black.withOpacity(.4), borderRadius: BorderRadius.circular(20)),
              child: Text('${_page + 1}/${widget.productImages.length}',
                  style: GoogleFonts.lato(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
            ))),
        ])),

        // Scrollable content panel (warm sand)
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(children: [
            SizedBox(height: imgH - 44),
            FadeTransition(opacity: _panelFade, child: SlideTransition(position: _panelSlide,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: _kSand,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
                  boxShadow: [BoxShadow(color: Color(0x33CE9B3A), blurRadius: 28, offset: Offset(0, -8))],
                ),
                child: Stack(children: [
                  Positioned.fill(child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
                    child: CustomPaint(painter: _ArcPainter(color: _C.gold)),
                  )),
                  Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Center(child: Padding(padding: const EdgeInsets.only(top: 14),
                          child: Container(width: 40, height: 4,
                              decoration: BoxDecoration(color: _C.gold.withOpacity(.35),
                                  borderRadius: BorderRadius.circular(2))))),

                      const SizedBox(height: 22),

                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Text(widget.productName, style: GoogleFonts.cormorantGaramond(
                            fontSize: 28, fontWeight: FontWeight.w700, color: _C.inkDark, height: 1.2))),
                        const SizedBox(width: 10),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Padding(padding: const EdgeInsets.only(top: 5),
                                child: Text('₹', style: GoogleFonts.lato(
                                    fontSize: 14, fontWeight: FontWeight.w700, color: _C.goldDim))),
                            Text(widget.productCost, style: GoogleFonts.cormorantGaramond(
                                fontSize: 36, fontWeight: FontWeight.w700, color: _C.crimson, height: 1.0)),
                          ]),
                          Text('per glass', style: GoogleFonts.lato(fontSize: 10, color: _C.inkMid)),
                        ]),
                      ]),

                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(child: Container(height: .5, color: _C.gold.withOpacity(.35))),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text('✦', style: TextStyle(color: _C.gold.withOpacity(.6), fontSize: 9))),
                        Expanded(child: Container(height: .5, color: _C.gold.withOpacity(.35))),
                      ]),
                      const SizedBox(height: 22),

                      Text('QUANTITY', style: GoogleFonts.lato(
                          fontSize: 10, fontWeight: FontWeight.w900, color: _C.inkMid, letterSpacing: 1.8)),
                      const SizedBox(height: 14),
                      Row(children: [
                        _QtyBtn(icon: Icons.remove_rounded, enabled: _qty > 1,
                            onTap: () { if (_qty > 1) { HapticFeedback.selectionClick(); setState(() => _qty--); } }),
                        const SizedBox(width: 12),
                        Container(width: 52, height: 52,
                          decoration: BoxDecoration(gradient: _kRoyal, borderRadius: BorderRadius.circular(14),
                              boxShadow: [BoxShadow(color: _C.crimson.withOpacity(.3), blurRadius: 12, offset: const Offset(0, 3))]),
                          child: Center(child: Text('$_qty', style: GoogleFonts.lato(
                              fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white))),
                        ),
                        const SizedBox(width: 12),
                        _QtyBtn(icon: Icons.add_rounded, enabled: true,
                            onTap: () { HapticFeedback.selectionClick(); setState(() => _qty++); }),
                        const Spacer(),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('TOTAL', style: GoogleFonts.lato(
                              fontSize: 9, fontWeight: FontWeight.w900, color: _C.inkMid, letterSpacing: 1.5)),
                          const SizedBox(height: 2),
                          Row(children: [
                            Text('₹', style: GoogleFonts.lato(
                                fontSize: 13, fontWeight: FontWeight.w700, color: _C.goldDim)),
                            Text(total % 1 == 0 ? total.toInt().toString() : total.toStringAsFixed(2),
                                style: GoogleFonts.cormorantGaramond(
                                    fontSize: 28, fontWeight: FontWeight.w700, color: _C.inkDark)),
                          ]),
                        ]),
                      ]),

                      const SizedBox(height: 26),
                      Container(height: .5, color: _C.gold.withOpacity(.28)),
                      const SizedBox(height: 22),

                      Text('HIGHLIGHTS', style: GoogleFonts.lato(
                          fontSize: 10, fontWeight: FontWeight.w900, color: _C.inkMid, letterSpacing: 1.8)),
                      const SizedBox(height: 14),
                      _highlightRow([['🥤', 'Fresh Daily'], ['🌿', 'Natural'], ['❤️', 'Handcrafted']]),

                      const SizedBox(height: 22),
                      Container(height: .5, color: _C.gold.withOpacity(.28)),
                      const SizedBox(height: 22),

                      Text('DESCRIPTION', style: GoogleFonts.lato(
                          fontSize: 10, fontWeight: FontWeight.w900, color: _C.inkMid, letterSpacing: 1.8)),
                      const SizedBox(height: 12),
                      Text(
                        widget.productDetails.isNotEmpty ? widget.productDetails
                            : 'A refreshing Mohabbat Ki Sharbat made with love and the finest ingredients, crafted to delight every single sip.',
                        style: GoogleFonts.lato(fontSize: 14.5, color: _C.inkMid, height: 1.85),
                      ),
                      const SizedBox(height: 120),
                    ]),
                  ),
                ]),
              ),
            )),
          ]),
        ),

        // Top nav
        SafeArea(child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            _GlassButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(ctx)),
            const Spacer(),
            GestureDetector(
              onTap: _toggle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: _inCart ? _kRoyal : null,
                  color: _inCart ? null : Colors.black.withOpacity(.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(_inCart ? 0 : .15)),
                  boxShadow: _inCart ? [BoxShadow(
                      color: _C.crimson.withOpacity(.45), blurRadius: 14, offset: const Offset(0, 3))] : [],
                ),
                child: Icon(_inCart ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined,
                    color: Colors.white, size: 18),
              ),
            ),
          ]),
        )),
      ]),

      // Bottom action bar — black
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        decoration: BoxDecoration(
          color: _C.obsidian,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.5), blurRadius: 24, offset: const Offset(0, -6))],
        ),
        child: SafeArea(child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.07),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _C.gold.withOpacity(.28)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_qty > 1 ? '$_qty × ₹${widget.productCost}' : 'Unit price',
                  style: GoogleFonts.lato(fontSize: 10, color: _C.goldLight, fontWeight: FontWeight.w500)),
              Row(children: [
                Text('₹', style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.w700, color: _C.gold)),
                Text(total % 1 == 0 ? total.toInt().toString() : total.toStringAsFixed(2),
                    style: GoogleFonts.cormorantGaramond(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
              ]),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(child: GestureDetector(
            onTap: _toggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              padding: const EdgeInsets.symmetric(vertical: 17),
              decoration: BoxDecoration(
                gradient: _inCart ? const LinearGradient(colors: [_C.error, Color(0xFFFF5252)]) : _kRoyal,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(
                    color: (_inCart ? _C.error : _C.crimson).withOpacity(.42),
                    blurRadius: 18, offset: const Offset(0, 6))],
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(_inCart ? Icons.remove_shopping_cart_outlined : Icons.shopping_bag_outlined,
                    color: Colors.white, size: 19),
                const SizedBox(width: 8),
                Text(_inCart ? 'Remove from Cart' : 'Add to Cart',
                    style: GoogleFonts.lato(fontSize: 15, fontWeight: FontWeight.w900,
                        color: Colors.white, letterSpacing: .5)),
              ]),
            ),
          )),
        ])),
      ),
    );
  }

  Widget _highlightRow(List<List<String>> items) => Row(children: items.map((item) =>
      Expanded(child: Container(
        margin: EdgeInsets.only(right: item == items.last ? 0 : 10),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: _C.sandDeep,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.gold.withOpacity(.22)),
        ),
        child: Column(children: [
          Text(item[0], style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 4),
          Text(item[1], style: GoogleFonts.lato(fontSize: 10, fontWeight: FontWeight.w700, color: _C.inkMid)),
        ]),
      ))).toList());
}

// ── Quantity button ───────────────────────────────────────────────────────────
class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.enabled, required this.onTap});
  @override
  Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 42, height: 42,
      decoration: BoxDecoration(
        color: enabled ? _C.crimson.withOpacity(.1) : _C.sandMid,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: enabled ? _C.crimson.withOpacity(.35) : _C.gold.withOpacity(.2)),
      ),
      child: Center(child: Icon(icon, color: enabled ? _C.crimson : _C.inkLight, size: 19)),
    ),
  );
}