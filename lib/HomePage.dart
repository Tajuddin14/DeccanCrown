import 'package:auth_test/Cart/Orders(bottomNavigationBar).dart';
import 'package:auth_test/ProfileSection/profilesection.dart';
import 'package:auth_test/Sarees/Interface.dart';
import 'package:auth_test/theme/premium_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppSizes {
  static const double smallScreenWidth = 320;
  static const double mediumScreenWidth = 768;
  static const double largeScreenWidth = 1024;
}

class HomePage extends StatefulWidget {
  const HomePage({Key? key, this.initialIndex = 0}) : super(key: key);

  final int initialIndex;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late int _currentIndex;
  final ValueNotifier<int> _homeReloadSignal = ValueNotifier<int>(0);

  late final List<Widget> _children = [
    SareeInterface(homeReloadSignal: _homeReloadSignal),
    const FoodOrdersPage(),
    const ProfileSection(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _children.length - 1);
  }

  @override
  void dispose() {
    _homeReloadSignal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PremiumTheme.bg,
      body: IndexedStack(
        index: _currentIndex,
        children: _children,
      ),
      extendBody: true,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            gradient: PremiumTheme.shellGradient,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: PremiumTheme.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final isActive = index == _currentIndex;

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    if (_currentIndex == index) {
                      if (index == 0) {
                        _homeReloadSignal.value++;
                      }
                      return;
                    }
                    setState(() => _currentIndex = index);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      gradient: isActive ? PremiumTheme.accentGradient : null,
                      color: isActive ? null : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isActive ? item.activeIcon : item.icon,
                          color: isActive ? Colors.white : PremiumTheme.muted,
                          size: 22,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.label,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isActive ? Colors.white : PremiumTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

const List<_NavItem> _items = [
  _NavItem(
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    label: 'Home',
  ),
  _NavItem(
    icon: Icons.receipt_long_outlined,
    activeIcon: Icons.receipt_long_rounded,
    label: 'Orders',
  ),
  _NavItem(
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
    label: 'Profile',
  ),
];
