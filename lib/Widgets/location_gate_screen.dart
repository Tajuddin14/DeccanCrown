import 'package:auth_test/Controllers/location_gate_controller.dart';
import 'package:auth_test/Models/delivery_models.dart';
import 'package:auth_test/Services/location_service.dart';
import 'package:auth_test/Widgets/map_location_picker_screen.dart';
import 'package:auth_test/theme/premium_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LocationGateScreen extends StatefulWidget {
  const LocationGateScreen({
    Key? key,
    required this.onAllowed,
  }) : super(key: key);

  final WidgetBuilder onAllowed;

  @override
  State<LocationGateScreen> createState() => _LocationGateScreenState();
}

class _LocationGateScreenState extends State<LocationGateScreen> {
  late final LocationGateController _controller;

  @override
  void initState() {
    super.initState();
    _controller = LocationGateController()..initialize();
    _controller.addListener(_handleStateChange);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleStateChange);
    _controller.dispose();
    super.dispose();
  }

  void _handleStateChange() {
    if (!mounted) return;
    if (_controller.state == LocationGateState.ready) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => widget.onAllowed(context),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    }
  }

  Future<void> _pickOnMap() async {
    final selection = await Navigator.of(context).push<ManualLocationSelection>(
      MaterialPageRoute(
        builder: (_) => const MapLocationPickerScreen(),
      ),
    );
    if (selection == null) return;
    await _controller.selectLocationManually(selection);
  }

  Future<void> _showManualLocationPicker() async {
    final selection = await showModalBottomSheet<ManualLocationSelection>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ManualLocationSheet(
        onSelected: (selection) => Navigator.pop(context, selection),
        onOpenMap: _pickOnMap,
      ),
    );

    if (selection == null) return;
    await _controller.selectLocationManually(selection);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: PremiumTheme.bg,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: _buildBody(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    switch (_controller.state) {
      case LocationGateState.loading:
      case LocationGateState.idle:
        return _StatusCard(
          icon: Icons.location_searching_rounded,
          title: 'Checking delivery availability',
          subtitle:
              'Detecting your location, matching the nearest Guntur zone, and loading restaurants.',
          child: const Padding(
            padding: EdgeInsets.only(top: 18),
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(PremiumTheme.accent),
            ),
          ),
        );
      case LocationGateState.permissionDenied:
      case LocationGateState.serviceDisabled:
        return _StatusCard(
          icon: Icons.location_disabled_rounded,
          title: 'Please enable location to continue',
          subtitle: _controller.message,
          child: _ActionColumn(
            primaryLabel: 'Retry',
            onPrimary: _controller.retry,
            secondaryLabel: 'Select location manually',
            onSecondary: _showManualLocationPicker,
            tertiaryLabel: 'Pick on map',
            onTertiary: _pickOnMap,
          ),
        );
      case LocationGateState.unsupported:
        return _buildComingSoon();
      case LocationGateState.error:
        return _StatusCard(
          icon: Icons.error_outline_rounded,
          title: 'Unable to detect location',
          subtitle: _controller.message,
          child: _ActionColumn(
            primaryLabel: 'Retry',
            onPrimary: _controller.retry,
            secondaryLabel: 'Select location manually',
            onSecondary: _showManualLocationPicker,
            tertiaryLabel: 'Pick on map',
            onTertiary: _pickOnMap,
          ),
        );
        case LocationGateState.ready:
        final result = _controller.result;
        return _StatusCard(
          icon: Icons.check_circle_rounded,
          title: 'Delivering to ${result?.areaLabel ?? 'Guntur'}',
          subtitle:
              'Zone: ${result?.zone.isNotEmpty == true ? result!.zone : 'Guntur'}  •  ETA ${result?.eta ?? '--'}  •  Delivery ₹${result?.deliveryCharge.toStringAsFixed(0) ?? '0'}',
          child: const Padding(
            padding: EdgeInsets.only(top: 18),
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(PremiumTheme.accent),
            ),
          ),
        );
    }
  }

  // ── Premium Coming Soon Screen ─────────────────────────────────────────────
  Widget _buildComingSoon() {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated map pin hero
          _ComingSoonPinHero(),
          const SizedBox(height: 24),
          // Title
          Text(
            'Coming Soon\nin Your Area!',
            textAlign: TextAlign.center,
            style: PremiumTheme.titleStyle(size: 28),
          ),
          const SizedBox(height: 12),
          // Subtitle
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: PremiumTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: PremiumTheme.border),
            ),
            child: Text(
              LocationService.outsideGunturMessage,
              textAlign: TextAlign.center,
              style: PremiumTheme.bodyStyle(size: 13),
            ),
          ),
          const SizedBox(height: 20),
          // Supported areas chips
          Text(
            'Currently serving:',
            style: PremiumTheme.bodyStyle(
              size: 12,
              weight: FontWeight.w700,
              color: PremiumTheme.accent,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: LocationService.gunturAreaNames
                .map((area) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: PremiumTheme.surfaceRaised,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: PremiumTheme.border),
                      ),
                      child: Text(
                        area,
                        style: PremiumTheme.bodyStyle(
                          size: 11,
                          weight: FontWeight.w600,
                          color: PremiumTheme.text,
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 24),
          // CTA buttons
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _showManualLocationPicker,
              style: ElevatedButton.styleFrom(
                backgroundColor: PremiumTheme.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              icon: const Icon(Icons.location_on_rounded, size: 20),
              label: Text(
                'Select Guntur Area',
                style: PremiumTheme.bodyStyle(
                  size: 14,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _controller.retry,
              style: OutlinedButton.styleFrom(
                foregroundColor: PremiumTheme.text,
                side: const BorderSide(color: PremiumTheme.border),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                'Retry GPS detection',
                style: PremiumTheme.bodyStyle(
                  size: 13,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: PremiumTheme.shellGradient,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: PremiumTheme.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              gradient: PremiumTheme.accentGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: PremiumTheme.muted,
              height: 1.5,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _ActionColumn extends StatelessWidget {
  const _ActionColumn({
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.tertiaryLabel,
    this.onTertiary,
  });

  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final String? tertiaryLabel;
  final VoidCallback? onTertiary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onPrimary,
              style: ElevatedButton.styleFrom(
                backgroundColor: PremiumTheme.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(primaryLabel),
            ),
          ),
          if (secondaryLabel != null && onSecondary != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onSecondary,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: PremiumTheme.border),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(secondaryLabel!),
              ),
            ),
          ],
          if (tertiaryLabel != null && onTertiary != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onTertiary,
              child: Text(
                tertiaryLabel!,
                style: TextStyle(color: PremiumTheme.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ManualLocationSheet extends StatefulWidget {
  const _ManualLocationSheet({
    required this.onSelected,
    required this.onOpenMap,
  });

  final ValueChanged<ManualLocationSelection> onSelected;
  final VoidCallback onOpenMap;

  @override
  State<_ManualLocationSheet> createState() => _ManualLocationSheetState();
}

class _ManualLocationSheetState extends State<_ManualLocationSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  static const _areas = <ManualLocationSelection>[
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Brodipet',
      latitude: 16.3065,
      longitude: 80.4367,
      pincode: '522002',
    ),
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Arundelpet',
      latitude: 16.2989,
      longitude: 80.4449,
      pincode: '522002',
    ),
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Lakshmipuram',
      latitude: 16.3148,
      longitude: 80.4223,
      pincode: '522007',
    ),
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Patnam Bazar',
      latitude: 16.2948,
      longitude: 80.4388,
      pincode: '522003',
    ),
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Kothapet',
      latitude: 16.2997,
      longitude: 80.4494,
      pincode: '522001',
    ),
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Nallapadu',
      latitude: 16.2846,
      longitude: 80.4120,
      pincode: '522005',
    ),
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Sitaram Nagar',
      latitude: 16.3012,
      longitude: 80.4526,
      pincode: '522001',
    ),
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Sangadigunta',
      latitude: 16.3079,
      longitude: 80.4481,
      pincode: '522003',
    ),
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Brindavan Gardens',
      latitude: 16.3236,
      longitude: 80.4274,
      pincode: '522006',
    ),
    ManualLocationSelection(
      city: 'Guntur',
      locality: 'Vidyanagar',
      latitude: 16.3184,
      longitude: 80.4313,
      pincode: '522007',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final areas = _areas
        .where(
          (area) =>
              area.locality.toLowerCase().contains(_query.toLowerCase()) ||
              area.city.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: PremiumTheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: PremiumTheme.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Select delivery area',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: PremiumTheme.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Search a Guntur locality or place a map pin.',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: PremiumTheme.muted,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search locality',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: PremiumTheme.bgSoft,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: widget.onOpenMap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: PremiumTheme.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Pick on map'),
              ),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: areas.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final area = areas[index];
                  return ListTile(
                    tileColor: PremiumTheme.bgSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    title: Text(
                      area.locality,
                      style: GoogleFonts.poppins(
                        color: PremiumTheme.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${area.city} • ${area.pincode ?? ''}',
                      style: GoogleFonts.poppins(
                        color: PremiumTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    onTap: () => widget.onSelected(area),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pulsing animated map pin for the Coming Soon screen.
class _ComingSoonPinHero extends StatefulWidget {
  const _ComingSoonPinHero();

  @override
  State<_ComingSoonPinHero> createState() => _ComingSoonPinHeroState();
}

class _ComingSoonPinHeroState extends State<_ComingSoonPinHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _glowOpacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.92, end: 1.06).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    _glowOpacity = Tween<double>(begin: 0.15, end: 0.45).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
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
      builder: (_, __) => SizedBox(
        width: 120,
        height: 120,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer glow ring
            Opacity(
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
            // Inner ring
            Opacity(
              opacity: _glowOpacity.value * 1.5,
              child: Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: PremiumTheme.accent,
                ),
              ),
            ),
            // Pin icon
            Transform.scale(
              scale: _scale.value,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: PremiumTheme.accentGradient,
                  shape: BoxShape.circle,
                  boxShadow: PremiumTheme.heroShadow,
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
