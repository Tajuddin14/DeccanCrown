import 'package:auth_test/Verification.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class _C {
  static const primary = Color(0xFFB5294E);
  static const primaryLight = Color(0xFFE07A95);
  static const primarySurface = Color(0xFFFDE8EF);
  static const gold = Color(0xFFD4A843);
  static const bg = Color(0xFFFDF5F7);
  static const surface = Color(0xFFFFFFFF);
  static const textDark = Color(0xFF1A1A2E);
  static const textMid = Color(0xFF6B7280);
}

class IntroScreen extends StatefulWidget {
  const IntroScreen({Key? key}) : super(key: key);

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final List<_IntroContent> introContent = [
    const _IntroContent(
      title: 'Welcome to Deccan Crown',
      description:
          'Premium everyday food ordering for Guntur with fast checkout, curated meals, and a cleaner ordering flow.',
      image: 'assets/new_deccan.png',
      gradientColors: [Color(0xFFFDE8EF), Color(0xFFFDF5F7)],
      accentColor: Color(0xFFB5294E),
      icon: Icons.restaurant_rounded,
      chip: 'Guntur-first experience',
    ),
    const _IntroContent(
      title: 'Search, sip, and snack faster',
      description:
          'Explore beverages, meals, desserts, and starters with a smoother premium interface.',
      image: 'assets/new_deccan.png',
      gradientColors: [Color(0xFFFFF3E0), Color(0xFFFDF5F7)],
      accentColor: Color(0xFFD4A843),
      icon: Icons.local_drink_rounded,
      chip: 'Everyday menu',
    ),
    const _IntroContent(
      title: 'Curated combos and quick picks',
      description:
          'Browse popular combinations, today’s specials, and comfort meals without festive-only screens.',
      image: 'assets/new_deccan.png',
      gradientColors: [Color(0xFFF7EEF8), Color(0xFFFDF5F7)],
      accentColor: Color(0xFF9C27B0),
      icon: Icons.lunch_dining_rounded,
      chip: 'Smart ordering',
    ),
    const _IntroContent(
      title: 'Delivery across selected Guntur areas',
      description:
          'Order in seconds and continue only with supported Guntur locations for a more reliable experience.',
      image: 'assets/new_deccan.png',
      gradientColors: [Color(0xFFE8F5E9), Color(0xFFFDF5F7)],
      accentColor: Color(0xFF10B981),
      icon: Icons.delivery_dining_rounded,
      chip: 'Reliable fulfilment',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    _animationController.reset();
    _animationController.forward();
  }

  void _onDone() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const SendOTPScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final content = introContent[_currentPage];

    return Scaffold(
      backgroundColor: _C.bg,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            itemCount: introContent.length,
            itemBuilder: (context, index) => _buildPage(introContent[index], size),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: _buildTopBar(content),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
              decoration: BoxDecoration(
                color: _C.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: _C.primary.withOpacity(0.08),
                    blurRadius: 24,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SmoothPageIndicator(
                    controller: _pageController,
                    count: introContent.length,
                    effect: ExpandingDotsEffect(
                      activeDotColor: content.accentColor,
                      dotColor: Colors.grey.shade200,
                      dotHeight: 8,
                      dotWidth: 8,
                      expansionFactor: 4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      if (_currentPage < introContent.length - 1)
                        TextButton(
                          onPressed: _onDone,
                          style: TextButton.styleFrom(
                            foregroundColor: _C.textMid,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            'Skip',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: _C.textMid,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 72),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          if (_currentPage < introContent.length - 1) {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeInOut,
                            );
                          } else {
                            _onDone();
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                content.accentColor,
                                content.accentColor.withOpacity(0.75),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: content.accentColor.withOpacity(0.35),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _currentPage < introContent.length - 1
                                    ? 'Next'
                                    : 'Get Started',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                _currentPage < introContent.length - 1
                                    ? Icons.arrow_forward_rounded
                                    : Icons.restaurant_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(_IntroContent content) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.78),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withOpacity(0.7)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: content.accentColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(content.icon, color: content.accentColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Deccan Crown',
                        style: GoogleFonts.playfairDisplay(
                          color: _C.primary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Serving selected Guntur locations',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: _C.textMid,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        if (_currentPage < introContent.length - 1)
          TextButton(
            onPressed: _onDone,
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.78),
              foregroundColor: _C.primary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: Text(
              'Skip',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }

  Widget _buildPage(_IntroContent content, Size size) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: content.gradientColors,
        ),
      ),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            SizedBox(height: size.height * 0.13),
            Container(
              height: size.height * 0.32,
              width: size.height * 0.32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: content.accentColor.withOpacity(0.07),
                border: Border.all(
                  color: content.accentColor.withOpacity(0.15),
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Image.asset(content.image, fit: BoxFit.contain),
                ),
              ),
            ),
            SizedBox(height: size.height * 0.04),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: content.accentColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: content.accentColor.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(content.icon, color: content.accentColor, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    content.chip,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: content.accentColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                content.title,
                style: GoogleFonts.playfairDisplay(
                  color: _C.textDark,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Text(
                content.description,
                style: GoogleFonts.poppins(
                  color: _C.textMid,
                  fontSize: 14,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: size.height * 0.25),
          ],
        ),
      ),
    );
  }
}

class _IntroContent {
  final String title;
  final String description;
  final String image;
  final List<Color> gradientColors;
  final Color accentColor;
  final IconData icon;
  final String chip;

  const _IntroContent({
    required this.title,
    required this.description,
    required this.image,
    required this.gradientColors,
    required this.accentColor,
    required this.icon,
    required this.chip,
  });
}
