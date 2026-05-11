import 'package:auth_test/Details.dart';
import 'package:auth_test/Profile/HelpSupportScreen.dart';
import 'package:auth_test/Verification.dart';
import 'package:auth_test/services/auth_session.dart';
import 'package:auth_test/theme/premium_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────────
class _T {
  static const bg = PremiumTheme.bg;
  static const surface = PremiumTheme.surface;
  static const surfaceRaised = PremiumTheme.surfaceRaised;
  static const card = PremiumTheme.surface;
  static const border = PremiumTheme.border;
  static const accent = PremiumTheme.accent;
  static const accentSoft = Color(0xFFFFEFE2);
  static const gold = Color(0xFFB87333);
  static const goldSoft = Color(0xFFFFF4E7);
  static const danger = PremiumTheme.danger;
  static const dangerSoft = Color(0xFFFFF0F0);
  static const success = PremiumTheme.success;
  static const muted = PremiumTheme.muted;
  static const divider = PremiumTheme.border;
  static const text = PremiumTheme.text;

  static const accentGradient = PremiumTheme.accentGradient;
  static const avatarGradient = PremiumTheme.accentGradient;

  static TextStyle display({
    double size = 28,
    FontWeight weight = FontWeight.w700,
    Color? color,
  }) =>
      GoogleFonts.poppins(
        fontSize: size,
        fontWeight: weight,
        color: color ?? text,
        letterSpacing: 0,
        height: 1.2,
      );

  static TextStyle label({
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) =>
      GoogleFonts.poppins(
        fontSize: size,
        fontWeight: weight,
        color: color ?? muted,
        letterSpacing: 0,
        height: 1.45,
      );
}

// ─────────────────────────────────────────────────
//  Main widget
// ─────────────────────────────────────────────────
class ProfileSection extends StatefulWidget {
  const ProfileSection({Key? key}) : super(key: key);

  @override
  State<ProfileSection> createState() => _ProfileSectionState();
}

class _ProfileSectionState extends State<ProfileSection>
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  bool _isLoading = true;
  bool _isUserLoggedIn = false;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  Map<String, dynamic> _userData = {
    'name': 'Guest User',
    'phone': '',
    'address': '',
    'pinCode': '',
    'gender': '',
    'gmail': '',
    'userId': '',
  };

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _loadUserData();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    _fadeCtrl.reset();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userPhone = prefs.getString('userPhone');
      final isRegistered = prefs.getBool('isUserRegistered') ?? false;

      if (userPhone == null || userPhone.isEmpty || !isRegistered) {
        if (!mounted) return;
        setState(() {
          _isUserLoggedIn = false;
          _isLoading = false;
        });
        _fadeCtrl.forward();
        return;
      }

      _isUserLoggedIn = true;
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('phone', isEqualTo: userPhone)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final userDoc = querySnapshot.docs.first;
        final data = userDoc.data();
        if (!mounted) return;
        setState(() {
          _userData = {
            'name': data['name'] ?? 'Guest User',
            'phone': data['phone'] ?? '',
            'address': data['address'] ?? '',
            'pinCode': data['pinCode'] ?? '',
            'gender': data['gender'] ?? '',
            'gmail': data['gmail'] ?? '',
            'userId': userDoc.id,
          };
        });
      }
    } catch (_) {
      if (!mounted) return;
      _snack('Failed to load profile data.', err: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _fadeCtrl.forward();
      }
    }
  }

  void _snack(String msg, {bool err = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(
          err
              ? Icons.error_outline_rounded
              : Icons.check_circle_outline_rounded,
          color: Colors.white,
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(msg,
              style: _T.label(color: Colors.white, weight: FontWeight.w600)),
        ),
      ]),
      backgroundColor: err ? _T.danger : _T.success,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      elevation: 0,
    ));
  }

  Future<void> _editProfile() async {
    if (!_isUserLoggedIn || (_userData['phone'] as String).isEmpty) {
      _snack('Please login to edit profile', err: true);
      return;
    }
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            UserDetailsScreen(phoneNumber: _userData['phone'] as String),
      ),
    );
    if (result == true || result == null) _loadUserData();
  }

  Future<void> _performLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await AuthSession.clear();
    await prefs.setBool('isUserRegistered', false);
    await prefs.remove('userPhone');
    if (!mounted) return;
    setState(() {
      _isUserLoggedIn = false;
      _userData = {
        'name': 'Guest User',
        'phone': '',
        'address': '',
        'pinCode': '',
        'gender': '',
        'gmail': '',
        'userId': '',
      };
    });
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SendOTPScreen()),
      (route) => false,
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _T.card,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: _T.border),
                boxShadow: PremiumTheme.cardShadow,
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: _T.dangerSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.logout_rounded,
                      color: _T.danger, size: 30),
                ),
                const SizedBox(height: 18),
                Text('Sign out?',
                    style: _T.display(size: 22, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                Text(
                  'You will need to verify your phone number again to access your account.',
                  textAlign: TextAlign.center,
                  style: _T.label(size: 13),
                ),
                const SizedBox(height: 24),
                Row(children: [
                  Expanded(
                      child: _OutlinedBtn(
                          label: 'Cancel',
                          onTap: () => Navigator.pop(ctx, false))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _FilledBtn(
                          label: 'Sign Out',
                          color: _T.danger,
                          onTap: () => Navigator.pop(ctx, true))),
                ]),
              ]),
            ),
          ),
        ) ??
        false;
    if (confirmed) await _performLogout();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: _T.bg,
      body: _isLoading
          ? const _LoadingShimmer()
          : FadeTransition(
              opacity: _fadeAnim,
              child: RefreshIndicator(
                color: _T.accent,
                backgroundColor: _T.surface,
                onRefresh: _loadUserData,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics()),
                  slivers: [
                    // ── Sticky app bar
                    SliverAppBar(
                      backgroundColor: _T.bg,
                      elevation: 0,
                      pinned: true,
                      expandedHeight: 0,
                      toolbarHeight: 56,
                      automaticallyImplyLeading: false,
                      title: Text('My Profile',
                          style: _T.display(size: 20, weight: FontWeight.w700)),
                      actions: [
                        _IconCircleBtn(
                          icon: Icons.refresh_rounded,
                          onTap: _loadUserData,
                        ),
                        const SizedBox(width: 16),
                      ],
                    ),

                    // ── Body
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // Profile hero card
                          _ProfileHeroCard(
                            userData: _userData,
                            isLoggedIn: _isUserLoggedIn,
                            onEdit: _editProfile,
                            onLogout: _confirmLogout,
                          ),
                          const SizedBox(height: 24),

                          if (_isUserLoggedIn) ...[
                            const _SectionLabel('Profile Details'),
                            const SizedBox(height: 10),
                            _InfoCard(tiles: [
                              _InfoTileData(
                                Icons.phone_outlined,
                                'Phone',
                                _userData['phone'] as String,
                                _T.accent,
                              ),
                              if ((_userData['gmail'] as String).isNotEmpty)
                                _InfoTileData(
                                  Icons.alternate_email_rounded,
                                  'Email',
                                  _userData['gmail'] as String,
                                  _T.accent,
                                ),
                              if ((_userData['gender'] as String).isNotEmpty)
                                _InfoTileData(
                                  Icons.badge_outlined,
                                  'Gender',
                                  _userData['gender'] as String,
                                  const Color(0xFFB97AE8),
                                ),
                            ]),
                            const SizedBox(height: 22),
                            const _SectionLabel('Delivery Details'),
                            const SizedBox(height: 10),
                            _InfoCard(tiles: [
                              _InfoTileData(
                                Icons.location_on_outlined,
                                'Service Area',
                                (_userData['address'] as String).isEmpty
                                    ? 'Select your service area'
                                    : _userData['address'] as String,
                                const Color(0xFF4AC9A0),
                              ),
                              _InfoTileData(
                                Icons.pin_drop_outlined,
                                'PIN Code',
                                (_userData['pinCode'] as String).isEmpty
                                    ? 'Not added'
                                    : _userData['pinCode'] as String,
                                const Color(0xFFE8C47A),
                              ),
                            ]),
                            const SizedBox(height: 22),
                            const _SectionLabel('Support'),
                            const SizedBox(height: 10),
                            _SupportCard(onTap: () {
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const HelpSupportScreen()));
                            }),
                            const SizedBox(height: 22),
                            _DangerZone(onLogout: _confirmLogout),
                          ] else ...[
                            _GuestCard(onSignIn: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const SendOTPScreen()),
                              ).then((_) => _loadUserData());
                            }),
                          ],
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// ─────────────────────────────────────────────────
//  Profile Hero Card
//  Avatar | Name + phone | Logout btn
//  ───────────────────────────────
//  [Edit Profile gradient button]
// ─────────────────────────────────────────────────
class _ProfileHeroCard extends StatelessWidget {
  final Map<String, dynamic> userData;
  final bool isLoggedIn;
  final VoidCallback onEdit;
  final VoidCallback onLogout;

  const _ProfileHeroCard({
    required this.userData,
    required this.isLoggedIn,
    required this.onEdit,
    required this.onLogout,
  });

  String get _initials {
    final name = (userData['name'] as String? ?? '').trim();
    if (name.isEmpty || name == 'Guest User') return 'G';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: PremiumTheme.heroBgGradient,
        border: Border.all(color: _T.border),
        boxShadow: PremiumTheme.heroShadow,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -34,
            right: -26,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _T.accent.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            bottom: -24,
            left: 28,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _T.gold.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Avatar + name row ──────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Avatar
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        gradient: _T.avatarGradient,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: _T.accent.withValues(alpha: 0.32),
                            blurRadius: 18,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _initials,
                          style: _T.display(
                              size: 24,
                              weight: FontWeight.w800,
                              color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Name + phone
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userData['name'] as String? ?? 'Guest User',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                _T.display(size: 20, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 7),
                          Row(children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isLoggedIn ? _T.success : _T.muted,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                isLoggedIn
                                    ? ((userData['phone'] as String).isEmpty
                                        ? 'Phone unavailable'
                                        : userData['phone'] as String)
                                    : 'Not signed in',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _T.label(size: 12),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _StatusChip(
                                label: isLoggedIn ? 'Verified' : 'Guest',
                                color: isLoggedIn ? _T.success : _T.muted,
                                filled: isLoggedIn,
                              ),
                              if (isLoggedIn)
                                const _StatusChip(
                                  label: 'Fashionables',
                                  color: _T.gold,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Logout icon (logged-in only)
                    if (isLoggedIn) ...[
                      const SizedBox(width: 10),
                      _IconCircleBtn(
                        icon: Icons.logout_rounded,
                        onTap: onLogout,
                        color: _T.surface,
                        iconColor: _T.danger,
                        size: 44,
                        radius: 15,
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 18),

                // ── Edit / guest hint ──────────────
                if (isLoggedIn)
                  _PrimaryActionBtn(
                    label: 'Edit Profile',
                    icon: Icons.edit_outlined,
                    onTap: onEdit,
                  )
                else
                  Text(
                    'Sign in to manage your profile, save delivery details, and reach support faster.',
                    style: _T.label(size: 12),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────
//  Section label
// ─────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 3,
        height: 14,
        decoration: BoxDecoration(
          gradient: _T.accentGradient,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        text.toUpperCase(),
        style: _T.label(
          size: 11,
          weight: FontWeight.w700,
          color: _T.muted,
        ),
      ),
    ]);
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;

  const _StatusChip({
    required this.label,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? color.withValues(alpha: 0.12) : _T.goldSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: _T.label(
          size: 10,
          weight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
//  Info card
// ─────────────────────────────────────────────────
class _InfoTileData {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _InfoTileData(this.icon, this.label, this.value, this.color);
}

class _InfoCard extends StatelessWidget {
  final List<_InfoTileData> tiles;
  const _InfoCard({required this.tiles});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _T.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _T.border),
        boxShadow: PremiumTheme.cardShadow,
      ),
      child: Column(
        children: [
          for (int i = 0; i < tiles.length; i++) ...[
            _InfoTileWidget(tile: tiles[i]),
            if (i < tiles.length - 1)
              const Divider(
                height: 1,
                thickness: 1,
                color: _T.divider,
                indent: 72,
                endIndent: 16,
              ),
          ],
        ],
      ),
    );
  }
}

class _InfoTileWidget extends StatelessWidget {
  final _InfoTileData tile;
  const _InfoTileWidget({required this.tile});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tile.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(tile.icon, color: tile.color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 1),
                Text(tile.label.toUpperCase(), style: _T.label(size: 11)),
                const SizedBox(height: 4),
                Text(
                  tile.value,
                  style: _T.label(
                    size: 14,
                    weight: FontWeight.w600,
                    color: _T.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────
//  Support card
// ─────────────────────────────────────────────────
class _SupportCard extends StatelessWidget {
  final VoidCallback onTap;
  const _SupportCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _T.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _T.border),
          boxShadow: PremiumTheme.cardShadow,
        ),
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: _T.accentSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.headset_mic_outlined,
                color: _T.accent, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Help & Support',
                  style: _T.label(
                      size: 15, weight: FontWeight.w700, color: _T.text)),
              const SizedBox(height: 3),
              Text('Reach our team, report issues, get answers.',
                  style: _T.label(size: 12)),
            ]),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _T.surfaceRaised,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.arrow_forward_ios_rounded,
                color: _T.muted, size: 13),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
//  Danger zone
// ─────────────────────────────────────────────────
class _DangerZone extends StatelessWidget {
  final VoidCallback onLogout;
  const _DangerZone({required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _T.dangerSoft,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _T.danger.withValues(alpha: 0.16)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.warning_amber_rounded, color: _T.danger, size: 16),
          const SizedBox(width: 6),
          Text('Danger Zone',
              style: _T.label(
                  size: 12, weight: FontWeight.w700, color: _T.danger)),
        ]),
        const SizedBox(height: 8),
        Text(
          'Signing out will remove your session from this device. You can sign back in anytime.',
          style: _T.label(size: 12),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: InkWell(
            onTap: onLogout,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: _T.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _T.danger.withValues(alpha: 0.28)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.logout_rounded, color: _T.danger, size: 17),
                  const SizedBox(width: 8),
                  Text('Sign Out',
                      style: _T.label(
                          size: 14, weight: FontWeight.w700, color: _T.danger)),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────
//  Guest card
// ─────────────────────────────────────────────────
class _GuestCard extends StatelessWidget {
  final VoidCallback onSignIn;
  const _GuestCard({required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: PremiumTheme.heroBgGradient,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _T.border),
        boxShadow: PremiumTheme.cardShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: _T.accentSoft,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.person_outline_rounded,
              color: _T.accent, size: 28),
        ),
        const SizedBox(height: 16),
        Text('Welcome back',
            style: _T.display(size: 24, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          'Sign in to manage your profile, save delivery details, and reach support faster.',
          style: _T.label(size: 13),
        ),
        const SizedBox(height: 22),
        _PrimaryActionBtn(
          label: 'Sign In',
          icon: Icons.login_rounded,
          onTap: onSignIn,
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────
//  Loading shimmer
// ─────────────────────────────────────────────────
class _LoadingShimmer extends StatefulWidget {
  const _LoadingShimmer();

  @override
  State<_LoadingShimmer> createState() => _LoadingShimmerState();
}

class _LoadingShimmerState extends State<_LoadingShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final op = 0.05 + _anim.value * 0.09;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: Column(children: [
              _box(height: 56, op: op),
              const SizedBox(height: 12),
              _box(height: 158, op: op),
              const SizedBox(height: 16),
              _box(height: 128, op: op),
              const SizedBox(height: 16),
              _box(height: 108, op: op),
              const SizedBox(height: 16),
              _box(height: 70, op: op),
            ]),
          ),
        );
      },
    );
  }

  Widget _box({required double height, required double op}) => Container(
        height: height,
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 0),
        decoration: BoxDecoration(
          color: _T.border.withValues(alpha: 0.42 + op),
          borderRadius: BorderRadius.circular(24),
        ),
      );
}

// ─────────────────────────────────────────────────
//  Reusable primitives
// ─────────────────────────────────────────────────
class _PrimaryActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _PrimaryActionBtn({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          gradient: _T.accentGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _T.accent.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(label,
                  style: _T.label(
                      size: 14, weight: FontWeight.w800, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconCircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final Color iconColor;
  final double size;
  final double radius;

  const _IconCircleBtn({
    required this.icon,
    required this.onTap,
    this.color = const Color(0x0A000000),
    this.iconColor = _T.text,
    this.size = 42,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: iconColor.withValues(alpha: 0.14),
            width: 1,
          ),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
    );
  }
}

class _FilledBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _FilledBtn(
      {required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(label,
              style: _T.label(
                  size: 14, weight: FontWeight.w700, color: Colors.white)),
        ),
      ),
    );
  }
}

class _OutlinedBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _OutlinedBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: _T.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _T.border),
        ),
        child: Center(
          child: Text(label,
              style:
                  _T.label(size: 14, weight: FontWeight.w600, color: _T.text)),
        ),
      ),
    );
  }
}
