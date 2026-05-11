import 'package:auth_test/Cart/SareeCartPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:math' as math;

// ══════════════════════════════════════════════════════════════════════════════
// DESIGN TOKENS
// ══════════════════════════════════════════════════════════════════════════════
class _C {
  static const primary        = Color(0xFFB5294E);
  static const primaryLight   = Color(0xFFE07A95);
  static const primarySurface = Color(0xFFFDE8EF);
  static const gold           = Color(0xFFCE9B3A);
  static const goldLight      = Color(0xFFEDD08A);
  static const goldDim        = Color(0xFF8A6520);
  static const obsidian       = Color(0xFF0D0608);
  // Ramadan night sky
  static const nightDeep      = Color(0xFF0F0A1E);
  static const nightMid       = Color(0xFF1C1033);
  static const nightLight     = Color(0xFF2A1848);
  // Warm sand (replaces white)
  static const sand           = Color(0xFFFDF3E3);
  static const sandMid        = Color(0xFFF5E6C8);
  static const sandDeep       = Color(0xFFF0D9A8);
  // Ink
  static const textDark       = Color(0xFF1A1A2E);
  static const textMid        = Color(0xFF6B7280);
  static const textLight      = Color(0xFFADB5BD);
  static const error          = Color(0xFFEF4444);
  static const success        = Color(0xFF10B981);
}

const _kRoyal = LinearGradient(
  colors: [Color(0xFF6D0E28), Color(0xFFB5294E), Color(0xFFE07A95)],
  begin: Alignment.topLeft, end: Alignment.bottomRight,
);
const _kGolden = LinearGradient(
  colors: [Color(0xFF8A6520), Color(0xFFCE9B3A), Color(0xFFEDD08A)],
  begin: Alignment.topLeft, end: Alignment.bottomRight,
);
const _kNight = LinearGradient(
  colors: [_C.nightDeep, _C.nightMid, _C.nightLight],
  begin: Alignment.topCenter, end: Alignment.bottomCenter,
);
const _kSand = LinearGradient(
  colors: [_C.sand, _C.sandMid],
  begin: Alignment.topLeft, end: Alignment.bottomRight,
);

// ══════════════════════════════════════════════════════════════════════════════
// RAMADAN PAINTERS
// ══════════════════════════════════════════════════════════════════════════════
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
        Offset(s.x * size.width, s.y * size.height), s.size,
        Paint()..color = _C.goldLight.withOpacity(opacity * s.brightness),
      );
    }
  }
  @override
  bool shouldRepaint(_StarsPainter old) => old.twinkle != twinkle;
}

class _CrescentPainter extends CustomPainter {
  final double opacity;
  const _CrescentPainter({required this.opacity});
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2, r = size.width * 0.44;
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawCircle(Offset(cx, cy), r,
        Paint()..color = _C.goldLight.withOpacity(opacity));
    canvas.drawCircle(Offset(cx + r * 0.4, cy - r * 0.08), r * 0.8,
        Paint()..color = const Color(0xFF000000)..blendMode = BlendMode.clear);
    canvas.restore();
    canvas.drawCircle(Offset(cx, cy), r * 1.3,
        Paint()..color = _C.gold.withOpacity(opacity * 0.15)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
  }
  @override
  bool shouldRepaint(_CrescentPainter old) => old.opacity != opacity;
}

class _ArcPainter extends CustomPainter {
  final Color color;
  const _ArcPainter({this.color = _C.gold});
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color.withOpacity(0.13)
      ..style = PaintingStyle.stroke..strokeWidth = 0.7;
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

class _LanternPainter extends CustomPainter {
  final double glow;
  final Color color;
  const _LanternPainter({required this.glow, required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, h = size.height, w = size.width, cy = h * 0.5;
    canvas.drawCircle(Offset(cx, cy), w * 0.95,
        Paint()..shader = RadialGradient(colors: [
          color.withOpacity(0.28 * glow), Colors.transparent,
        ]).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.95)));
    canvas.drawLine(Offset(cx, 0), Offset(cx, h * 0.07),
        Paint()..color = _C.gold.withOpacity(0.7)..strokeWidth = 0.8..style = PaintingStyle.stroke);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(cx - w * 0.13, h * 0.06, w * 0.26, h * 0.09), const Radius.circular(3)),
        Paint()..color = _C.gold.withOpacity(0.9));
    final body = Path()
      ..moveTo(cx, h * 0.15)
      ..lineTo(cx + w * 0.42, h * 0.26)
      ..lineTo(cx + w * 0.46, h * 0.76)
      ..lineTo(cx, h * 0.88)
      ..lineTo(cx - w * 0.46, h * 0.76)
      ..lineTo(cx - w * 0.42, h * 0.26)
      ..close();
    canvas.drawPath(body, Paint()..color = color.withOpacity(0.82));
    canvas.drawPath(body, Paint()..color = _C.gold.withOpacity(0.85)
      ..style = PaintingStyle.stroke..strokeWidth = 1.0);
    final lp = Paint()..color = _C.gold.withOpacity(0.22)..strokeWidth = 0.5..style = PaintingStyle.stroke;
    for (int i = 1; i <= 4; i++) {
      final y = h * 0.26 + (h * 0.5) * i / 5;
      canvas.drawLine(Offset(cx - w * 0.4, y), Offset(cx + w * 0.4, y), lp);
    }
    canvas.drawLine(Offset(cx, h * 0.26), Offset(cx, h * 0.76), lp);
    canvas.drawCircle(Offset(cx, cy), w * 0.28,
        Paint()..shader = RadialGradient(colors: [
          Colors.white.withOpacity(0.45 * glow),
          color.withOpacity(0.25 * glow),
          Colors.transparent,
        ]).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.28)));
    canvas.drawLine(Offset(cx, h * 0.88), Offset(cx, h),
        Paint()..color = _C.gold.withOpacity(0.6)..strokeWidth = 0.8..style = PaintingStyle.stroke);
  }
  @override
  bool shouldRepaint(_LanternPainter old) => old.glow != glow;
}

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
        child: SizedBox(width: size, height: size * 1.65,
            child: CustomPaint(painter: _LanternPainter(glow: glow, color: color))),
      );
    },
  );
}

// ── Glass button ──────────────────────────────────────────────────────────────
class _GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool badgeDot;
  const _GlassButton({required this.icon, required this.onTap, this.badgeDot = false});
  @override
  Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(.15)),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Icon(icon, color: Colors.white, size: 18),
        if (badgeDot)
          Positioned(top: -3, right: -3, child: Container(
              width: 7, height: 7,
              decoration: const BoxDecoration(color: _C.gold, shape: BoxShape.circle))),
      ]),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// SPECIAL BOXES PAGE
// ══════════════════════════════════════════════════════════════════════════════
class TodaysSpecial extends StatefulWidget {
  @override
  State<TodaysSpecial> createState() => _SpecialBoxesState();
}

class _SpecialBoxesState extends State<TodaysSpecial> with TickerProviderStateMixin {
  final CollectionReference fetchData =
  FirebaseFirestore.instance.collection('TodaysSpecials');

  String? userPhoneNumber;
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  bool isLoggedIn = false;

  late AnimationController _twinkle, _glow, _sway, _crescent, _enter;
  late Animation<double> _heroFade, _bodyFade;
  late Animation<Offset> _heroSlide, _bodySlide;

  @override
  void initState() {
    super.initState();
    _loadUserPhone();
    _searchController.addListener(() => setState(() => _searchQuery = _searchController.text));

    _twinkle  = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _glow     = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
    _sway     = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    _crescent = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
    _enter    = AnimationController(vsync: this, duration: const Duration(milliseconds: 950));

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
    _searchController.dispose();
    _twinkle.dispose(); _glow.dispose(); _sway.dispose();
    _crescent.dispose(); _enter.dispose();
    super.dispose();
  }

  Future<void> _loadUserPhone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? phone = prefs.getString('userPhone');
      setState(() {
        if (phone != null && phone.isNotEmpty) {
          userPhoneNumber = phone.replaceAll(RegExp(r'[^\w]'), '');
          if (userPhoneNumber!.startsWith('91') && userPhoneNumber!.length > 10)
            userPhoneNumber = userPhoneNumber!.substring(2);
          isLoggedIn = true;
        } else {
          isLoggedIn = false;
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() { isLoggedIn = false; _isLoading = false; });
    }
    _enter.forward();
  }

  void _navigateToCart() => Navigator.push(context,
      MaterialPageRoute(builder: (_) => SareeCartPage(isLoggedIn: isLoggedIn)));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
    if (_isLoading) return _loadingScreen();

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

          // ── Floating lanterns ──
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
          Positioned(top: 42, right: 68,
            child: AnimatedBuilder(animation: _crescent, builder: (_, __) {
              final op = 0.5 + 0.28 * math.sin(_crescent.value * 2 * math.pi);
              return SizedBox(width: 28, height: 28,
                  child: CustomPaint(painter: _CrescentPainter(opacity: op)));
            }),
          ),

          // ── Main scroll ──
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: FadeTransition(opacity: _heroFade,
                    child: SlideTransition(position: _heroSlide,
                        child: _buildHero(size))),
              ),
              SliverToBoxAdapter(
                child: FadeTransition(opacity: _bodyFade,
                    child: SlideTransition(position: _bodySlide,
                        child: _buildSearchSection())),
              ),
              _buildProductSliver(),
            ],
          ),

          // ── Floating cart pill ──
          Positioned(bottom: 24, right: 20,
            child: FadeTransition(opacity: _bodyFade,
                child: _CartPill(onTap: _navigateToCart, glowCtrl: _glow)),
          ),
        ]),
      ),
    );
  }

  Widget _buildHero(Size size) {
    return Container(
      color: Colors.transparent,
      child: SafeArea(bottom: false, child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          child: Row(children: [
            _GlassButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('DECCAN CROWN', style: GoogleFonts.lato(
                  fontSize: 9, color: _C.gold, fontWeight: FontWeight.w900, letterSpacing: 2.5)),
              Text('Iftar Boxes', style: GoogleFonts.cormorantGaramond(
                  fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white, height: 1.0)),
            ])),
            AnimatedBuilder(
              animation: _glow,
              builder: (_, child) {
                final g = 0.15 + 0.08 * math.sin(_glow.value * 2 * math.pi);
                return GestureDetector(
                  onTap: _navigateToCart,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(g),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _C.gold.withOpacity(.3)),
                      boxShadow: [BoxShadow(color: _C.gold.withOpacity(g * 0.8), blurRadius: 12)],
                    ),
                    child: Stack(clipBehavior: Clip.none, children: [
                      const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 18),
                      if (isLoggedIn)
                        Positioned(top: -3, right: -3, child: Container(
                            width: 7, height: 7,
                            decoration: const BoxDecoration(color: _C.gold, shape: BoxShape.circle))),
                    ]),
                  ),
                );
              },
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
            _statChip(Icons.card_giftcard_outlined, 'Curated'),
            const SizedBox(width: 10),
            _statChip(Icons.delivery_dining_outlined, 'Free Delivery'),
            const SizedBox(width: 10),
            _statChip(Icons.star_rounded, 'Premium'),
          ]),
        ),
      ])),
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
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1C1033), Color(0xFF2A1848), Color(0xFF1C1033)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [BoxShadow(color: _C.gold.withOpacity(.1), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: Stack(children: [
        Positioned.fill(child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: CustomPaint(painter: _ArcPainter()),
        )),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
          child: Column(children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _C.gold.withOpacity(.28)),
                boxShadow: [BoxShadow(color: _C.gold.withOpacity(.08), blurRadius: 16, offset: const Offset(0, 5))],
              ),
              child: TextField(
                controller: _searchController,
                style: GoogleFonts.lato(fontSize: 15, color: Colors.white, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: 'Search special boxes…',
                  hintStyle: GoogleFonts.lato(color: Colors.white.withOpacity(.4), fontSize: 14),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 10),
                    child: Icon(Icons.search_rounded, color: _C.goldLight.withOpacity(.8), size: 20),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? GestureDetector(
                      onTap: _searchController.clear,
                      child: Container(
                        margin: const EdgeInsets.only(right: 10),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(.1), shape: BoxShape.circle),
                        child: Icon(Icons.close_rounded, color: Colors.white.withOpacity(.6), size: 14),
                      )) : null,
                  filled: true, fillColor: Colors.transparent,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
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
                    Text('Add to cart & track your orders',
                        style: GoogleFonts.lato(fontSize: 11, color: Colors.white.withOpacity(.55))),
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
              Text('Our Boxes', style: GoogleFonts.cormorantGaramond(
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
    return StreamBuilder(
      stream: fetchData.where('isAvailable', isEqualTo: true).snapshots(),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return SliverFillRemaining(child: Container(
              decoration: const BoxDecoration(gradient: _kSand), child: _centerLoader()));
        if (snapshot.hasError)
          return SliverFillRemaining(child: _stateView(
              Icons.error_outline_rounded, _C.error, 'Something went wrong', 'Please try again later'));
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
          return SliverFillRemaining(child: _stateView(
              Icons.inventory_2_outlined, Colors.white54, 'No boxes available', 'Check back soon'));

        final data = snapshot.data!.docs;
        final filtered = _searchQuery.isEmpty
            ? data
            : data.where((doc) => doc['name'].toString().toLowerCase()
            .contains(_searchQuery.toLowerCase())).toList();

        if (filtered.isEmpty)
          return SliverFillRemaining(child: _stateView(
              Icons.search_off_rounded, Colors.white54,
              'No results for "$_searchQuery"', 'Try different keywords',
              actionLabel: 'Clear Search', onAction: _searchController.clear));

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, childAspectRatio: 0.48,
              crossAxisSpacing: 14, mainAxisSpacing: 18,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final item = filtered[index];
              final d = item.data() as Map<String, dynamic>;
              return SpecialBoxCard(
                productImages:   List<String>.from(d['image_urls'] ?? []),
                productName:     d['name'] ?? '',
                productId:       item.id,
                productCost:     d['price']?.toString() ?? '0',
                userPhoneNumber: userPhoneNumber,
                isLoggedIn:      isLoggedIn,
                serves:          d['serves']?.toString() ?? '',
                itemsCount:      d['items_count']?.toString() ?? '',
                contains:        d['contains'] ?? '',
                isPremium:       d['is_premium'] ?? false,
                description:     d['description'] ?? '',
                index:           index,
              );
            }, childCount: filtered.length),
          ),
        );
      },
    );
  }

  Widget _loadingScreen() => Scaffold(
    body: Container(decoration: const BoxDecoration(gradient: _kNight),
      child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: _kRoyal, shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: _C.primary.withOpacity(.4), blurRadius: 24)]),
            child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)),
        const SizedBox(height: 22),
        Text('Preparing your boxes…', style: GoogleFonts.cormorantGaramond(
            fontSize: 18, fontWeight: FontWeight.w700, color: _C.goldLight)),
      ])),
    ),
  );

  Widget _centerLoader() => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    const CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5),
    const SizedBox(height: 16),
    Text('Loading boxes…', style: GoogleFonts.lato(fontSize: 13, color: _C.textMid)),
  ]));

  Widget _stateView(IconData icon, Color col, String title, String sub,
      {String? actionLabel, VoidCallback? onAction}) =>
      Container(decoration: const BoxDecoration(gradient: _kSand),
        child: Center(child: Padding(padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: col.withOpacity(.08), shape: BoxShape.circle),
                child: Icon(icon, size: 48, color: col)),
            const SizedBox(height: 20),
            Text(title, style: GoogleFonts.cormorantGaramond(
                fontSize: 20, fontWeight: FontWeight.w700, color: _C.textDark), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(sub, style: GoogleFonts.lato(fontSize: 13, color: _C.textMid), textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              GestureDetector(onTap: onAction, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                decoration: BoxDecoration(gradient: _kRoyal, borderRadius: BorderRadius.circular(30),
                    boxShadow: [BoxShadow(color: _C.primary.withOpacity(.3), blurRadius: 12, offset: const Offset(0, 4))]),
                child: Text(actionLabel, style: GoogleFonts.lato(
                    fontWeight: FontWeight.w800, fontSize: 13, color: Colors.white)),
              )),
            ],
          ]),
        )),
      );
}

// ── Floating cart pill ────────────────────────────────────────────────────────
class _CartPill extends StatelessWidget {
  final VoidCallback onTap;
  final AnimationController glowCtrl;
  const _CartPill({required this.onTap, required this.glowCtrl});
  @override
  Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: AnimatedBuilder(
      animation: glowCtrl,
      builder: (_, child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(
          gradient: _kRoyal, borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(
            color: _C.primary.withOpacity(.38 + .08 * math.sin(glowCtrl.value * 2 * math.pi)),
            blurRadius: 18 + 6 * math.sin(glowCtrl.value * 2 * math.pi),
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
// SPECIAL BOX CARD
// ══════════════════════════════════════════════════════════════════════════════
class SpecialBoxCard extends StatefulWidget {
  final List<String> productImages;
  final String productName, productCost, productId;
  final String? userPhoneNumber;
  final bool isLoggedIn;
  final String serves, itemsCount, contains, description;
  final bool isPremium;
  final int index;

  const SpecialBoxCard({
    required this.productImages, required this.productName,
    required this.productCost, required this.productId,
    required this.userPhoneNumber, required this.isLoggedIn,
    this.serves = '', this.itemsCount = '', this.contains = '',
    this.isPremium = false, this.description = '', this.index = 0,
  });

  @override
  _SpecialBoxCardState createState() => _SpecialBoxCardState();
}

class _SpecialBoxCardState extends State<SpecialBoxCard> with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  bool isAddedToCart = false;
  int _currentPage = 0;
  late AnimationController _press, _cartAnim;
  late Animation<double> _pressAnim, _cartScale;

  @override
  void initState() {
    super.initState();
    if (widget.isLoggedIn) _checkCart();
    _pageController.addListener(() {
      final next = _pageController.page!.round();
      if (_currentPage != next) setState(() => _currentPage = next);
    });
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
  void dispose() { _pageController.dispose(); _press.dispose(); _cartAnim.dispose(); super.dispose(); }

  Future<void> _checkCart() async {
    if (widget.userPhoneNumber == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users').doc(widget.userPhoneNumber)
          .collection('cart').doc(widget.productId).get();
      if (mounted) setState(() => isAddedToCart = doc.exists);
    } catch (_) {}
  }

  void _toggleCart() async {
    if (!widget.isLoggedIn) { _showSnack('Please sign in to add items to cart', isError: true); return; }
    HapticFeedback.lightImpact();
    _cartAnim.forward(from: 0);
    final cartRef = FirebaseFirestore.instance
        .collection('users').doc(widget.userPhoneNumber)
        .collection('cart').doc(widget.productId);
    try {
      if (isAddedToCart) {
        await cartRef.delete();
        setState(() => isAddedToCart = false);
        _showSnack('Removed from cart', isError: true);
      } else {
        final doc = await cartRef.get();
        if (doc.exists) {
          await cartRef.update({'quantity': FieldValue.increment(1)});
        } else {
          await cartRef.set({
            'itemId': widget.productId, 'id': widget.productId,
            'name': widget.productName,
            'price': double.tryParse(widget.productCost) ?? 0.0,
            'cost': double.tryParse(widget.productCost) ?? 0.0,
            'quantity': 1,
            'imageUrl': widget.productImages.isNotEmpty ? widget.productImages[0] : '',
            'image_urls': widget.productImages, 'description': widget.description,
            'serves': widget.serves, 'contains': widget.contains,
            'is_premium': widget.isPremium, 'source': 'specialbox',
            'addedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        setState(() => isAddedToCart = true);
        _showSnack('Added to cart!');
      }
    } catch (_) {}
  }

  void _showSnack(String msg, {bool isError = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          Icon(isError ? Icons.remove_circle_outline : Icons.check_circle_outline,
              color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Text(msg, style: GoogleFonts.lato(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
        backgroundColor: isError ? _C.error : _C.success,
        behavior: SnackBarBehavior.floating, margin: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ));

  void _openDetail() => Navigator.push(context, MaterialPageRoute(
      builder: (_) => SpecialBoxDetailScreen(
        productImages: widget.productImages, productName: widget.productName,
        productCost: widget.productCost, productId: widget.productId,
        userPhoneNumber: widget.userPhoneNumber, isLoggedIn: widget.isLoggedIn,
        serves: widget.serves, itemsCount: widget.itemsCount,
        contains: widget.contains, isPremium: widget.isPremium,
        description: widget.description, isInCart: isAddedToCart,
        onCartChanged: (v) => setState(() => isAddedToCart = v),
      )));

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _press.forward(),
      onTapUp:   (_) { _press.reverse(); _openDetail(); },
      onTapCancel: () => _press.reverse(),
      child: ScaleTransition(
        scale: _pressAnim,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_C.sand, _C.sandMid],
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _C.gold.withOpacity(.2)),
            boxShadow: [
              BoxShadow(color: _C.gold.withOpacity(.14), blurRadius: 18, offset: const Offset(0, 7)),
              BoxShadow(color: _C.primary.withOpacity(.06), blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Column(children: [
              // ── Image area ──
              Expanded(flex: 58, child: Stack(children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: widget.productImages.isEmpty ? 1 : widget.productImages.length,
                  itemBuilder: (_, i) {
                    if (widget.productImages.isEmpty) return Container(color: _C.sandMid,
                        child: const Center(child: Icon(Icons.card_giftcard_rounded, color: _C.primary, size: 40)));
                    return Hero(tag: '${widget.productId}_image_$i',
                      child: CachedNetworkImage(imageUrl: widget.productImages[i],
                          fit: BoxFit.cover, width: double.infinity,
                          placeholder: (_, __) => Container(color: _C.sandMid,
                              child: const Center(child: CircularProgressIndicator(color: _C.primary, strokeWidth: 2))),
                          errorWidget: (_, __, ___) => Container(color: _C.sandMid,
                              child: const Center(child: Icon(Icons.image_not_supported_outlined, color: _C.primary, size: 32)))),
                    );
                  },
                ),

                // Crimson top accent
                Positioned(top: 0, left: 0, right: 0,
                    child: Container(height: 3, decoration: const BoxDecoration(gradient: _kRoyal))),

                // Bottom scrim
                Positioned(bottom: 0, left: 0, right: 0,
                    child: Container(height: 56, decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter,
                            colors: [Colors.black.withOpacity(.45), Colors.transparent])))),

                // Page dots
                if (widget.productImages.length > 1)
                  Positioned(bottom: 9, left: 0, right: 0,
                      child: Center(child: SmoothPageIndicator(controller: _pageController,
                          count: widget.productImages.length,
                          effect: ExpandingDotsEffect(dotHeight: 4, dotWidth: 4, spacing: 3,
                              activeDotColor: _C.goldLight, dotColor: Colors.white.withOpacity(.4))))),

                // Cart button
                Positioned(top: 10, right: 10,
                    child: ScaleTransition(scale: _cartScale, child: GestureDetector(
                      onTap: _toggleCart,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: isAddedToCart ? _kRoyal : null,
                          color: isAddedToCart ? null : Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(
                              color: (isAddedToCart ? _C.primary : Colors.black).withOpacity(.18),
                              blurRadius: 8, offset: const Offset(0, 2))],
                        ),
                        child: Icon(isAddedToCart ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined,
                            color: isAddedToCart ? Colors.white : _C.primary, size: 16),
                      ),
                    ))),

                // Badge
                Positioned(top: 10, left: 10,
                    child: widget.isPremium
                        ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(gradient: _kGolden, borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: _C.gold.withOpacity(.4), blurRadius: 6)]),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.star_rounded, color: Colors.white, size: 10),
                        const SizedBox(width: 3),
                        Text('Premium', style: GoogleFonts.lato(
                            fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white)),
                      ]),
                    )
                        : widget.index < 3
                        ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(gradient: _kGolden, borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: _C.gold.withOpacity(.4), blurRadius: 6)]),
                      child: Text('NEW', style: GoogleFonts.lato(
                          fontSize: 8, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1)),
                    )
                        : const SizedBox()),
              ])),

              // ── Info area (warm sand) ──
              Expanded(flex: 42, child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_C.sandMid, _C.sandDeep],
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.productName, style: GoogleFonts.cormorantGaramond(
                      fontSize: 15, fontWeight: FontWeight.w700, color: _C.textDark, height: 1.2),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (widget.serves.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text('Serves ${widget.serves}', style: GoogleFonts.lato(
                        fontSize: 10, color: _C.primary, fontWeight: FontWeight.w600)),
                  ] else if (widget.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(widget.description, style: GoogleFonts.lato(
                        fontSize: 10, color: _C.textMid, height: 1.3),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                  const Spacer(),
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('₹', style: GoogleFonts.lato(fontSize: 11, fontWeight: FontWeight.w700, color: _C.goldDim)),
                    Text(widget.productCost, style: GoogleFonts.cormorantGaramond(
                        fontSize: 20, fontWeight: FontWeight.w700, color: _C.primary)),
                    const Spacer(),
                    if (isAddedToCart)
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
                    decoration: BoxDecoration(gradient: _kRoyal, borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: _C.primary.withOpacity(.25), blurRadius: 8, offset: const Offset(0, 3))]),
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
}

// ══════════════════════════════════════════════════════════════════════════════
// DETAIL SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class SpecialBoxDetailScreen extends StatefulWidget {
  final List<String> productImages;
  final String productName, productCost, productId;
  final String? userPhoneNumber;
  final bool isLoggedIn;
  final String serves, itemsCount, contains, description;
  final bool isPremium, isInCart;
  final Function(bool) onCartChanged;

  const SpecialBoxDetailScreen({
    required this.productImages, required this.productName,
    required this.productCost, required this.productId,
    required this.userPhoneNumber, required this.isLoggedIn,
    required this.serves, required this.itemsCount,
    required this.contains, required this.isPremium,
    required this.description, required this.isInCart,
    required this.onCartChanged,
  });

  @override
  _SpecialBoxDetailScreenState createState() => _SpecialBoxDetailScreenState();
}

class _SpecialBoxDetailScreenState extends State<SpecialBoxDetailScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool isAddedToCart = false;

  late AnimationController _panel, _sway, _glow, _twinkle, _crescent;
  late Animation<double> _panelFade;
  late Animation<Offset> _panelSlide;

  @override
  void initState() {
    super.initState();
    isAddedToCart = widget.isInCart;
    _pageController.addListener(() {
      final next = _pageController.page!.round();
      if (_currentPage != next) setState(() => _currentPage = next);
    });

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
    _pageController.dispose(); _panel.dispose();
    _sway.dispose(); _glow.dispose(); _twinkle.dispose(); _crescent.dispose();
    super.dispose();
  }

  void _toggleCart() async {
    if (!widget.isLoggedIn) { _showSnack('Please sign in to add to cart', isError: true); return; }
    HapticFeedback.lightImpact();
    final cartRef = FirebaseFirestore.instance
        .collection('users').doc(widget.userPhoneNumber)
        .collection('cart').doc(widget.productId);
    try {
      if (isAddedToCart) {
        await cartRef.delete();
        setState(() => isAddedToCart = false); widget.onCartChanged(false);
        _showSnack('Removed from cart', isError: true);
      } else {
        final doc = await cartRef.get();
        if (doc.exists) {
          await cartRef.update({'quantity': FieldValue.increment(1)});
        } else {
          await cartRef.set({
            'itemId': widget.productId, 'id': widget.productId,
            'name': widget.productName,
            'price': double.tryParse(widget.productCost) ?? 0.0,
            'cost': double.tryParse(widget.productCost) ?? 0.0,
            'quantity': 1,
            'imageUrl': widget.productImages.isNotEmpty ? widget.productImages[0] : '',
            'image_urls': widget.productImages, 'description': widget.description,
            'serves': widget.serves, 'contains': widget.contains,
            'is_premium': widget.isPremium, 'source': 'specialbox',
            'addedAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        setState(() => isAddedToCart = true); widget.onCartChanged(true);
        _showSnack('Added to cart!');
      }
    } catch (_) {}
  }

  void _showSnack(String msg, {bool isError = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          Icon(isError ? Icons.remove_circle_outline : Icons.check_circle_outline,
              color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Text(msg, style: GoogleFonts.lato(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
        backgroundColor: isError ? _C.error : _C.success,
        behavior: SnackBarBehavior.floating, margin: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final imgH = size.height * 0.50;

    return Scaffold(
      backgroundColor: _C.nightDeep,
      extendBodyBehindAppBar: true,
      body: Stack(children: [
        // Night sky
        Positioned.fill(child: Container(decoration: const BoxDecoration(gradient: _kNight))),

        // Stars above image
        Positioned(top: 0, left: 0, right: 0, height: imgH,
            child: AnimatedBuilder(animation: _twinkle,
                builder: (_, __) => CustomPaint(
                    painter: _StarsPainter(twinkle: _twinkle.value, stars: _kStars)))),

        // Crescent
        Positioned(top: 52, right: 76,
            child: AnimatedBuilder(animation: _crescent, builder: (_, __) {
              final op = 0.5 + 0.28 * math.sin(_crescent.value * 2 * math.pi);
              return SizedBox(width: 30, height: 30,
                  child: CustomPaint(painter: _CrescentPainter(opacity: op)));
            })),

        // Lanterns
        _FloatingLantern(swayCtrl: _sway, glowCtrl: _glow,
            size: 22, left: 16, top: imgH * 0.22,
            color: const Color(0xFFD4821A), swayPhase: 0.1, swayAmp: 4),
        _FloatingLantern(swayCtrl: _sway, glowCtrl: _glow,
            size: 18, left: size.width - 48, top: imgH * 0.3,
            color: const Color(0xFF9B1B3B), swayPhase: 0.55, swayAmp: 5),

        // Hero image
        SizedBox(height: imgH, child: Stack(children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.productImages.isEmpty ? 1 : widget.productImages.length,
            itemBuilder: (_, i) {
              if (widget.productImages.isEmpty) return Container(color: _C.sandMid,
                  child: const Center(child: Icon(Icons.card_giftcard_rounded, color: _C.primary, size: 64)));
              return Hero(tag: '${widget.productId}_image_$i',
                child: CachedNetworkImage(imageUrl: widget.productImages[i],
                    fit: BoxFit.cover, width: double.infinity,
                    placeholder: (_, __) => Container(color: _C.sandMid,
                        child: const Center(child: CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5))),
                    errorWidget: (_, __, ___) => Container(color: _C.sandMid,
                        child: const Center(child: Icon(Icons.image_not_supported_outlined, color: _C.primary, size: 48)))),
              );
            },
          ),
          // Blend to sand panel
          Positioned(bottom: 0, left: 0, right: 0,
              child: Container(height: 200, decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter,
                      colors: [_C.sand, _C.sand.withOpacity(0.0)])))),
          // Top scrim
          Positioned(top: 0, left: 0, right: 0,
              child: Container(height: 160, decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [Colors.black.withOpacity(.55), Colors.transparent])))),

          if (widget.productImages.length > 1)
            Positioned(bottom: 90, left: 0, right: 0,
                child: Center(child: SmoothPageIndicator(controller: _pageController,
                    count: widget.productImages.length,
                    effect: ExpandingDotsEffect(dotHeight: 6, dotWidth: 6, spacing: 5,
                        activeDotColor: _C.goldLight, dotColor: Colors.white.withOpacity(.3))))),

          if (widget.isPremium)
            Positioned(bottom: 60, left: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(gradient: _kGolden, borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: _C.gold.withOpacity(.4), blurRadius: 8)]),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.star_rounded, color: Colors.white, size: 12),
                    const SizedBox(width: 4),
                    Text('Premium', style: GoogleFonts.lato(
                        fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                  ]),
                )),

          if (widget.productImages.length > 1)
            Positioned(bottom: 60, right: 20,
                child: SafeArea(bottom: false, child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(.4), borderRadius: BorderRadius.circular(20)),
                  child: Text('${_currentPage + 1}/${widget.productImages.length}',
                      style: GoogleFonts.lato(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                ))),
        ])),

        // Scrollable sand content panel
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
                    child: CustomPaint(painter: _ArcPainter()),
                  )),
                  Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Center(child: Padding(padding: const EdgeInsets.only(top: 14),
                          child: Container(width: 40, height: 4,
                              decoration: BoxDecoration(color: _C.gold.withOpacity(.35),
                                  borderRadius: BorderRadius.circular(2))))),

                      const SizedBox(height: 22),

                      // Name + price
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Text(widget.productName, style: GoogleFonts.cormorantGaramond(
                            fontSize: 26, fontWeight: FontWeight.w700, color: _C.textDark, height: 1.25))),
                        const SizedBox(width: 12),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Padding(padding: const EdgeInsets.only(top: 5),
                                child: Text('₹', style: GoogleFonts.lato(
                                    fontSize: 14, fontWeight: FontWeight.w700, color: _C.goldDim))),
                            Text(widget.productCost, style: GoogleFonts.cormorantGaramond(
                                fontSize: 34, fontWeight: FontWeight.w700, color: _C.primary, height: 1.0)),
                          ]),
                          Text('per box', style: GoogleFonts.lato(fontSize: 10, color: _C.textMid)),
                        ]),
                      ]),

                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(child: Container(height: .5, color: _C.gold.withOpacity(.35))),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text('✦', style: TextStyle(color: _C.gold.withOpacity(.6), fontSize: 9))),
                        Expanded(child: Container(height: .5, color: _C.gold.withOpacity(.35))),
                      ]),
                      const SizedBox(height: 20),

                      // Info chips
                      Wrap(spacing: 10, runSpacing: 8, children: [
                        if (widget.serves.isNotEmpty)
                          _infoBadge(Icons.people_outline_rounded, 'Serves ${widget.serves}', _C.primary),
                        if (widget.itemsCount.isNotEmpty)
                          _infoBadge(Icons.restaurant_menu_rounded, '${widget.itemsCount} items', _C.gold),
                        if (widget.isPremium)
                          _infoBadge(Icons.star_rounded, 'Premium', _C.gold),
                      ]),

                      const SizedBox(height: 22),
                      Container(height: .5, color: _C.gold.withOpacity(.28)),
                      const SizedBox(height: 22),

                      Text('DESCRIPTION', style: GoogleFonts.lato(
                          fontSize: 10, fontWeight: FontWeight.w900, color: _C.textMid, letterSpacing: 1.8)),
                      const SizedBox(height: 12),
                      Text(
                        widget.description.isNotEmpty ? widget.description
                            : 'A premium Iftar box curated with the finest selections.',
                        style: GoogleFonts.lato(fontSize: 14.5, color: _C.textMid, height: 1.85),
                      ),

                      if (widget.contains.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Container(height: .5, color: _C.gold.withOpacity(.28)),
                        const SizedBox(height: 22),
                        Text("WHAT'S INSIDE", style: GoogleFonts.lato(
                            fontSize: 10, fontWeight: FontWeight.w900, color: _C.textMid, letterSpacing: 1.8)),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity, padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _C.sandDeep,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _C.gold.withOpacity(.25)),
                          ),
                          child: Text(widget.contains, style: GoogleFonts.lato(
                              fontSize: 14, color: _C.textDark, height: 1.7)),
                        ),
                      ],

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
            _GlassButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
            const Spacer(),
            GestureDetector(
              onTap: _toggleCart,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: isAddedToCart ? _kRoyal : null,
                  color: isAddedToCart ? null : Colors.black.withOpacity(.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(isAddedToCart ? 0 : .15)),
                  boxShadow: isAddedToCart ? [BoxShadow(
                      color: _C.primary.withOpacity(.45), blurRadius: 14, offset: const Offset(0, 3))] : [],
                ),
                child: Icon(isAddedToCart ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined,
                    color: Colors.white, size: 18),
              ),
            ),
          ]),
        )),
      ]),

      // ── Bottom action bar (black) ──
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
              Text('Price', style: GoogleFonts.lato(fontSize: 10, color: _C.goldLight, fontWeight: FontWeight.w500)),
              Row(children: [
                Text('₹', style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.w700, color: _C.gold)),
                Text(widget.productCost, style: GoogleFonts.cormorantGaramond(
                    fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
              ]),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(child: GestureDetector(
            onTap: _toggleCart,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(vertical: 17),
              decoration: BoxDecoration(
                gradient: isAddedToCart
                    ? const LinearGradient(colors: [_C.error, Color(0xFFFF6B6B)])
                    : _kRoyal,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(
                    color: (isAddedToCart ? _C.error : _C.primary).withOpacity(.42),
                    blurRadius: 18, offset: const Offset(0, 6))],
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(isAddedToCart ? Icons.remove_shopping_cart_outlined : Icons.shopping_bag_outlined,
                    color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(isAddedToCart ? 'Remove from Cart' : 'Add to Cart',
                    style: GoogleFonts.lato(fontSize: 15, fontWeight: FontWeight.w900,
                        color: Colors.white, letterSpacing: .5)),
              ]),
            ),
          )),
        ])),
      ),
    );
  }

  Widget _infoBadge(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: color.withOpacity(.12), borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(.3)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 6),
      Text(label, style: GoogleFonts.lato(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    ]),
  );
}