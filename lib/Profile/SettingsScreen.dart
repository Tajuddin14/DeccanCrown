import 'package:auth_test/theme/premium_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _locationEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      _locationEnabled = prefs.getBool('locationEnabled') ?? true;
    });
  }

  Future<void> _saveNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);
    setState(() => _notificationsEnabled = value);
  }

  Future<void> _toggleLocation(bool value) async {
    if (!value) {
      await Geolocator.openLocationSettings();
    } else {
      final permission = await Geolocator.requestPermission();
      final enabled = permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('locationEnabled', enabled);
      if (mounted) setState(() => _locationEnabled = enabled);
    }
  }

  Future<void> _shareApp() async {
    const text =
        'Check out Deccan Crown — premium delivery in Guntur!\nhttps://play.google.com/store/apps/details?id=com.deccancrown.app';
    final uri = Uri(
      scheme: 'https',
      host: 'wa.me',
      queryParameters: {'text': text},
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse('https://deccancrown.app/privacy');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: PremiumTheme.bodyStyle(color: Colors.white, size: 13),
        ),
        backgroundColor: PremiumTheme.success,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PremiumTheme.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── App Bar ─────────────────────────────────────────────
          SliverAppBar(
            backgroundColor: PremiumTheme.bg,
            elevation: 0,
            pinned: true,
            toolbarHeight: 56,
            leading: IconButton(
              icon: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: PremiumTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: PremiumTheme.border),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: PremiumTheme.text,
                  size: 18,
                ),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Settings',
              style: PremiumTheme.titleStyle(size: 20),
            ),
          ),

          // ── Body ────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Notifications ─────────────────────────────────
                const _SectionLabel('Notifications'),
                const SizedBox(height: 10),
                _SettingsCard(children: [
                  _SwitchTile(
                    icon: _notificationsEnabled
                        ? Icons.notifications_rounded
                        : Icons.notifications_off_rounded,
                    iconColor: PremiumTheme.accent,
                    title: 'Push Notifications',
                    subtitle: 'Order updates, offers and delivery alerts',
                    value: _notificationsEnabled,
                    onChanged: _saveNotifications,
                  ),
                ]),

                const SizedBox(height: 22),

                // ── Privacy & Location ─────────────────────────────
                const _SectionLabel('Privacy & Location'),
                const SizedBox(height: 10),
                _SettingsCard(children: [
                  _SwitchTile(
                    icon: Icons.location_on_rounded,
                    iconColor: const Color(0xFF4AC9A0),
                    title: 'Location Services',
                    subtitle: 'Required for delivery zone detection',
                    value: _locationEnabled,
                    onChanged: _toggleLocation,
                  ),
                  const _Divider(),
                  _ArrowTile(
                    icon: Icons.privacy_tip_outlined,
                    iconColor: PremiumTheme.info,
                    title: 'Privacy Policy',
                    subtitle: 'Read how we handle your data',
                    onTap: _openPrivacyPolicy,
                  ),
                ]),

                const SizedBox(height: 22),

                // ── About ──────────────────────────────────────────
                const _SectionLabel('About'),
                const SizedBox(height: 10),
                _SettingsCard(children: [
                  _ArrowTile(
                    icon: Icons.share_rounded,
                    iconColor: PremiumTheme.accent,
                    title: 'Share App',
                    subtitle: 'Invite friends to Deccan Crown',
                    onTap: _shareApp,
                  ),
                  const _Divider(),
                  _ArrowTile(
                    icon: Icons.star_rounded,
                    iconColor: const Color(0xFFF5C518),
                    title: 'Rate Us',
                    subtitle: 'Enjoying the app? Leave a review',
                    onTap: () => _snack('Opening store…'),
                  ),
                  const _Divider(),
                  const _InfoTile(
                    icon: Icons.info_outline_rounded,
                    iconColor: Color(0xFF98A1B3),
                    title: 'App Version',
                    value: '1.0.0',
                  ),
                ]),

                const SizedBox(height: 28),

                // ── Brand Footer ───────────────────────────────────
                const _BrandFooter(),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section label
// ─────────────────────────────────────────────────────────────────────────────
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
          gradient: PremiumTheme.accentGradient,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        text.toUpperCase(),
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: PremiumTheme.muted,
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Card container
// ─────────────────────────────────────────────────────────────────────────────
class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PremiumTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: PremiumTheme.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0FFF7A18),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Switch tile
// ─────────────────────────────────────────────────────────────────────────────
class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          _IconBox(icon: icon, color: iconColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: PremiumTheme.titleStyle(size: 15)),
                const SizedBox(height: 3),
                Text(subtitle, style: PremiumTheme.bodyStyle(size: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: PremiumTheme.accent,
            activeTrackColor: PremiumTheme.accent.withValues(alpha: 0.28),
            inactiveThumbColor: PremiumTheme.muted,
            inactiveTrackColor: PremiumTheme.border,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Arrow tile (tappable nav row)
// ─────────────────────────────────────────────────────────────────────────────
class _ArrowTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ArrowTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _IconBox(icon: icon, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: PremiumTheme.titleStyle(size: 15)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: PremiumTheme.bodyStyle(size: 12)),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: PremiumTheme.muted,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Info tile (display only)
// ─────────────────────────────────────────────────────────────────────────────
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          _IconBox(icon: icon, color: iconColor),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title, style: PremiumTheme.titleStyle(size: 15)),
          ),
          Text(
            value,
            style: PremiumTheme.bodyStyle(
              size: 13,
              weight: FontWeight.w600,
              color: PremiumTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Icon box
// ─────────────────────────────────────────────────────────────────────────────
class _IconBox extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _IconBox({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Divider
// ─────────────────────────────────────────────────────────────────────────────
class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: PremiumTheme.border,
      indent: 74,
      endIndent: 16,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Brand footer
// ─────────────────────────────────────────────────────────────────────────────
class _BrandFooter extends StatelessWidget {
  const _BrandFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFFFF1E5), Color(0xFFFFD8BB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFD3B2)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: PremiumTheme.accentGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x59FF7A18),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) =>
                      PremiumTheme.accentGradient.createShader(bounds),
                  child: Text(
                    'Deccan Crown',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Premium delivery · Guntur',
                  style: PremiumTheme.bodyStyle(size: 11),
                ),
              ],
            ),
          ),
          Text(
            'v1.0.0',
            style: PremiumTheme.bodyStyle(size: 12, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}