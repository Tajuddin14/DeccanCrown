import 'package:auth_test/OrderTracking/food_tracking_controller.dart';
import 'package:auth_test/HomePage.dart';
import 'package:auth_test/theme/premium_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class FoodOrderTrackingPage extends StatefulWidget {
  final String orderId;
  final int amount;

  const FoodOrderTrackingPage({
    Key? key,
    required this.orderId,
    required this.amount,
  }) : super(key: key);

  @override
  State<FoodOrderTrackingPage> createState() => _FoodOrderTrackingPageState();
}

class _FoodOrderTrackingPageState extends State<FoodOrderTrackingPage>
    with TickerProviderStateMixin {
  late final FoodTrackingController _controller;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  late final AnimationController _moveController;

  static const List<_TrackingStep> _steps = [
    _TrackingStep(
      key: 'confirmed',
      title: 'Order Confirmed',
      description: 'We received your order and payment.',
      icon: Icons.check_circle_outline_rounded,
    ),
    _TrackingStep(
      key: 'preparing',
      title: 'Preparing',
      description: 'The kitchen is preparing your items fresh.',
      icon: Icons.soup_kitchen_outlined,
    ),
    _TrackingStep(
      key: 'out_for_delivery',
      title: 'Out for Delivery',
      description: 'Your rider is on the way to your location.',
      icon: Icons.delivery_dining_rounded,
    ),
    _TrackingStep(
      key: 'delivered',
      title: 'Delivered',
      description: 'Order completed. Enjoy your meal.',
      icon: Icons.verified_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = FoodTrackingController(orderId: widget.orderId)..addListener(_onControllerChanged);
    _controller.start();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _moveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _pulseController.dispose();
    _moveController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    final flash = _controller.state.flashMessage;
    if (!mounted || flash == null || flash.isEmpty) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PremiumTheme.surfaceRaised,
        content: Text(
          flash,
          style: PremiumTheme.bodyStyle(color: Colors.white, size: 12),
        ),
      ),
    );
    _controller.clearFlashMessage();
  }

  int get _statusIndex => FoodTrackingController.statusIndex(_controller.state.orderData);

  String get _statusText =>
      FoodTrackingController.statusLabelFromKey(
        FoodTrackingController.currentStatus(_controller.state.orderData),
      );

  Future<void> _handleBack() async {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }

    navigator.pushReplacement(
      MaterialPageRoute(
        builder: (_) => const HomePage(initialIndex: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final state = _controller.state;

        return PopScope(
          canPop: Navigator.of(context).canPop(),
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            _handleBack();
          },
          child: Scaffold(
            backgroundColor: PremiumTheme.bg,
            body: SafeArea(
              child: state.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(PremiumTheme.accent),
                      ),
                    )
                  : state.orderData == null
                      ? _buildUnavailable(state.error)
                      : RefreshIndicator(
                          color: PremiumTheme.accent,
                          onRefresh: _controller.refresh,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                            children: [
                              _buildHero(),
                              const SizedBox(height: 18),
                              _buildRouteCard(),
                              const SizedBox(height: 18),
                              _buildSupportStrip(),
                              const SizedBox(height: 18),
                              _buildTimelineCard(),
                              const SizedBox(height: 18),
                              _buildItemsCard(),
                            ],
                          ),
                        ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHero() {
    final eta = _controller.etaMinutes;
    final progress = (_statusIndex / (_steps.length - 1)).clamp(0.0, 1.0);

    // ETA color logic: green < 10 min, orange 10-20 min, muted > 20 min
    final etaColor = eta == 0
        ? PremiumTheme.success
        : eta < 10
            ? PremiumTheme.success
            : eta < 20
                ? PremiumTheme.accent
                : PremiumTheme.muted;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: PremiumTheme.heroBgGradient,
        border: Border.all(color: PremiumTheme.border),
        boxShadow: PremiumTheme.heroShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: _handleBack,
                style: IconButton.styleFrom(
                  backgroundColor: PremiumTheme.surfaceRaised,
                  foregroundColor: PremiumTheme.text,
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: PremiumTheme.surfaceRaised,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: PremiumTheme.border),
                ),
                child: Text(
                  'Order #${widget.orderId.substring(widget.orderId.length > 8 ? widget.orderId.length - 8 : 0)}',
                  style: PremiumTheme.bodyStyle(
                    size: 11,
                    weight: FontWeight.w700,
                    color: PremiumTheme.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('Live order tracking', style: PremiumTheme.titleStyle(size: 26)),
          const SizedBox(height: 6),
          Text(
            _controller.hasLiveLocation
                ? 'Rider coordinates are coming in live from Firestore.'
                : 'Live status tracking is active.',
            style: PremiumTheme.bodyStyle(size: 12),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ScaleTransition(
                  scale: _pulseAnimation,
                  child: _heroMetric(
                    eta == 0 ? 'Arrived!' : '$eta min',
                    'ETA',
                    Icons.schedule_rounded,
                    highlight: etaColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _heroMetric(
                  'Rs ${widget.amount}',
                  'Order total',
                  Icons.receipt_long_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_controller.hasLiveLocation) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: PremiumTheme.surfaceRaised,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: PremiumTheme.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.gps_fixed_rounded,
                      color: PremiumTheme.success, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Real rider location active',
                      style: PremiumTheme.bodyStyle(
                        size: 11,
                        weight: FontWeight.w700,
                        color: PremiumTheme.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // Status label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: PremiumTheme.accentGradient,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _statusText,
              style: PremiumTheme.bodyStyle(
                size: 13,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Progress track
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: PremiumTheme.bgSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                widthFactor: progress == 0 ? 0.06 : progress,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    gradient: PremiumTheme.accentGradient,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                top: -13,
                left: (MediaQuery.of(context).size.width - 84) * progress,
                child: ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: PremiumTheme.accentGradient,
                      shape: BoxShape.circle,
                      boxShadow: PremiumTheme.heroShadow,
                    ),
                    child: const Icon(
                      Icons.delivery_dining_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Icon(Icons.access_time_rounded,
                  color: PremiumTheme.muted, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Last update at ${_controller.updatedAtLabel}',
                  style: PremiumTheme.bodyStyle(
                    size: 11,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }



  Widget _heroMetric(String value, String label, IconData icon,
      {Color? highlight}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PremiumTheme.surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PremiumTheme.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: highlight ?? PremiumTheme.accent, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: PremiumTheme.titleStyle(size: 17,
                      color: highlight ?? PremiumTheme.text),
                ),
                const SizedBox(height: 2),
                Text(label, style: PremiumTheme.bodyStyle(size: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteCard() {
    final progress = (_statusIndex / (_steps.length - 1)).clamp(0.0, 1.0);
    final driver = _controller.driverLocation;
    final destination = _controller.destinationLocation;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Delivery route', style: PremiumTheme.titleStyle(size: 18)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: PremiumTheme.surfaceRaised,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusText,
                  style: PremiumTheme.bodyStyle(
                    size: 10,
                    weight: FontWeight.w700,
                    color: PremiumTheme.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 188,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF111924), Color(0xFF141A23), Color(0xFF10131A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: _controller.hasLiveLocation && driver != null && destination != null
                  ? Stack(
                      children: [
                        GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: _midpoint(driver, destination),
                            zoom: 13.2,
                          ),
                          myLocationButtonEnabled: false,
                          zoomControlsEnabled: false,
                          compassEnabled: false,
                          mapToolbarEnabled: false,
                          liteModeEnabled: true,
                          markers: {
                            Marker(
                              markerId: const MarkerId('rider'),
                              position: LatLng(driver.latitude, driver.longitude),
                              infoWindow: const InfoWindow(title: 'Rider'),
                            ),
                            Marker(
                              markerId: const MarkerId('destination'),
                              position: LatLng(destination.latitude, destination.longitude),
                              infoWindow: const InfoWindow(title: 'Delivery address'),
                            ),
                          },
                          polylines: {
                            Polyline(
                              polylineId: const PolylineId('route'),
                              points: [
                                LatLng(driver.latitude, driver.longitude),
                                LatLng(destination.latitude, destination.longitude),
                              ],
                              color: PremiumTheme.accent,
                              width: 5,
                            ),
                          },
                        ),
                        Positioned(
                          left: 14,
                          top: 14,
                          child: _mapBadge(Icons.delivery_dining_rounded, 'Live rider map'),
                        ),
                        Positioned(
                          right: 14,
                          top: 14,
                          child: _mapBadge(Icons.schedule_rounded, _statusText),
                        ),
                      ],
                    )
                  : Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _MapPatternPainter(),
                          ),
                        ),
                        Positioned(
                          left: 22,
                          bottom: 24,
                          child: _mapPin(
                            Icons.storefront_outlined,
                            driver != null ? 'Kitchen / rider' : 'Kitchen',
                          ),
                        ),
                        Positioned(
                          right: 22,
                          top: 24,
                          child: _mapPin(Icons.home_outlined, destination != null ? 'Address' : 'You'),
                        ),
                        Positioned(
                          left: 52 + (progress * 180),
                          top: 58,
                          child: AnimatedBuilder(
                            animation: _moveController,
                            builder: (context, child) {
                              final y = _controller.hasLiveLocation
                                  ? (_moveController.value - 0.5) * 6
                                  : (_moveController.value - 0.5) * 10;
                              return Transform.translate(
                                offset: Offset(0, y),
                                child: child,
                              );
                            },
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                gradient: PremiumTheme.accentGradient,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x55FF7A18),
                                    blurRadius: 14,
                                    offset: Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.delivery_dining_rounded, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          if (_controller.hasLiveLocation) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _locationPill(
                  'Rider',
                  '${driver!.latitude.toStringAsFixed(4)}, ${driver.longitude.toStringAsFixed(4)}',
                ),
                _locationPill(
                  'Destination',
                  '${destination!.latitude.toStringAsFixed(4)}, ${destination.longitude.toStringAsFixed(4)}',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }


  Widget _locationPill(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: PremiumTheme.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: PremiumTheme.bodyStyle(size: 10, color: PremiumTheme.accentSoft)),
          const SizedBox(height: 4),
          Text(value, style: PremiumTheme.bodyStyle(size: 11, weight: FontWeight.w700, color: PremiumTheme.text)),
        ],
      ),
    );
  }

  Widget _mapPin(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: PremiumTheme.surfaceRaised,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: PremiumTheme.border),
          ),
          child: Icon(icon, color: PremiumTheme.accentSoft, size: 18),
        ),
        const SizedBox(height: 6),
        Text(label, style: PremiumTheme.bodyStyle(size: 10)),
      ],
    );
  }

  Widget _mapBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xCC11151D),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: PremiumTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: PremiumTheme.accentSoft),
          const SizedBox(width: 6),
          Text(
            label,
            style: PremiumTheme.bodyStyle(
              size: 10,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  LatLng _midpoint(TrackingLatLng start, TrackingLatLng end) {
    return LatLng(
      (start.latitude + end.latitude) / 2,
      (start.longitude + end.longitude) / 2,
    );
  }

  Widget _buildSupportStrip() {
    final riderName = _controller.riderName;
    final riderPhone = _controller.riderPhone;
    final hasRider = riderPhone.isNotEmpty;

    // Derive initials from rider name for avatar
    final parts = riderName.trim().split(' ');
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : riderName.isNotEmpty
            ? riderName[0].toUpperCase()
            : '?';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(24)),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: PremiumTheme.accentGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initials,
                style: PremiumTheme.titleStyle(
                  size: 20,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  riderName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PremiumTheme.titleStyle(size: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  hasRider ? riderPhone : 'Rider will be assigned soon',
                  style: PremiumTheme.bodyStyle(
                    size: 12,
                    color: hasRider ? PremiumTheme.text : PremiumTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          // Call button
          if (hasRider) ...[
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () async {
                final uri = Uri.parse('tel:$riderPhone');
                // Use url_launcher if available; graceful no-op if not
                try {
                  // ignore: deprecated_member_use
                  await launchUrl(uri);
                } catch (_) {}
              },
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: PremiumTheme.accentGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: PremiumTheme.heroShadow,
                ),
                child: const Icon(
                  Icons.phone_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // _actionCard is kept for internal use elsewhere
  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: PremiumTheme.accentGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PremiumTheme.titleStyle(size: 15),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: PremiumTheme.bodyStyle(size: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard() {
    final statusIndex = _statusIndex;
    final history = _controller.statusHistory;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order journey', style: PremiumTheme.titleStyle(size: 18)),
          const SizedBox(height: 18),
          ...List.generate(_steps.length, (index) {
            final step = _steps[index];
            final isCompleted = index < statusIndex;
            final isActive = index == statusIndex;
            final reached = index <= statusIndex;
            final historyEntry =
                history.cast<Map<String, dynamic>?>().firstWhere(
                      (entry) =>
                          entry?['status']
                              ?.toString()
                              .toLowerCase() ==
                          step.key,
                      orElse: () => null,
                    );
            return Padding(
              padding: EdgeInsets.only(
                  bottom: index == _steps.length - 1 ? 0 : 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Step indicator column
                  Column(
                    children: [
                      // ── Circle icon ──
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutBack,
                        width: isActive ? 46 : 42,
                        height: isActive ? 46 : 42,
                        decoration: BoxDecoration(
                          gradient: reached
                              ? PremiumTheme.accentGradient
                              : null,
                          color: reached ? null : PremiumTheme.surfaceRaised,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: reached
                                ? Colors.transparent
                                : PremiumTheme.border,
                            width: isActive ? 2.5 : 1,
                          ),
                          boxShadow: isActive
                              ? PremiumTheme.heroShadow
                              : null,
                        ),
                        child: isActive
                            ? ScaleTransition(
                                scale: _pulseAnimation,
                                child: Icon(
                                  step.icon,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              )
                            : Icon(
                                isCompleted
                                    ? Icons.check_rounded
                                    : step.icon,
                                color: reached
                                    ? Colors.white
                                    : PremiumTheme.muted,
                                size: 20,
                              ),
                      ),
                      // ── Connector line ──
                      if (index != _steps.length - 1)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          width: 2,
                          height: 40,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            gradient: reached && index < statusIndex
                                ? PremiumTheme.accentGradient
                                : null,
                            color: reached && index < statusIndex
                                ? null
                                : PremiumTheme.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  // ── Text content ──
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  step.title,
                                  style: PremiumTheme.titleStyle(
                                    size: 15,
                                    color: reached
                                        ? PremiumTheme.text
                                        : PremiumTheme.muted,
                                  ),
                                ),
                              ),
                              if (isActive)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0x1AFF7A18),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                        color: const Color(0x33FF7A18)),
                                  ),
                                  child: Text(
                                    'Now',
                                    style: PremiumTheme.bodyStyle(
                                      size: 10,
                                      weight: FontWeight.w700,
                                      color: PremiumTheme.accent,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            historyEntry?['message']
                                        ?.toString()
                                        .trim()
                                        .isNotEmpty ==
                                    true
                                ? historyEntry!['message'].toString()
                                : step.description,
                            style: PremiumTheme.bodyStyle(size: 11),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatTimelineTime(
                                historyEntry?['timestamp']),
                            style: PremiumTheme.bodyStyle(
                              size: 10,
                              weight: FontWeight.w700,
                              color: reached
                                  ? PremiumTheme.accent
                                  : PremiumTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _formatTimelineTime(dynamic value) {
    final parsed = value is DateTime
        ? value
        : value is String
            ? DateTime.tryParse(value)
            : null;
    if (parsed != null) {
      return DateFormat('dd MMM, hh:mm a').format(parsed);
    }
    return 'Awaiting update';
  }

  Widget _buildItemsCard() {
    final items = _controller.items;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order items', style: PremiumTheme.titleStyle(size: 18)),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Text(
              'Items will appear here once the order payload is available.',
              style: PremiumTheme.bodyStyle(size: 12),
            )
          else
            ...items.take(4).map((item) {
              final qty = (item['quantity'] ?? 1).toString();
              final name =
                  (item['name'] ?? item['title'] ?? 'Menu item').toString();
              final price =
                  (item['price'] ?? item['amount'] ?? 0).toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: PremiumTheme.surfaceRaised,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: PremiumTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: PremiumTheme.accentGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        qty,
                        style: PremiumTheme.bodyStyle(
                          size: 13,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PremiumTheme.titleStyle(size: 13),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0x1AFF7A18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Rs $price',
                        style: PremiumTheme.bodyStyle(
                          size: 12,
                          weight: FontWeight.w700,
                          color: PremiumTheme.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }


  Widget _buildUnavailable(String? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(28)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.receipt_long_outlined, color: PremiumTheme.accent, size: 42),
              const SizedBox(height: 14),
              Text('Order details unavailable', style: PremiumTheme.titleStyle(size: 22)),
              const SizedBox(height: 8),
              Text(
                error ?? 'We could not find a live order update for this order yet. Please refresh in a moment.',
                textAlign: TextAlign.center,
                style: PremiumTheme.bodyStyle(size: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackingStep {
  final String key;
  final String title;
  final String description;
  final IconData icon;

  const _TrackingStep({
    required this.key,
    required this.title,
    required this.description,
    required this.icon,
  });
}

class _MapPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final accentPaint = Paint()
      ..shader = const LinearGradient(
        colors: [PremiumTheme.accent, PremiumTheme.accentStrong],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final road = Path()
      ..moveTo(34, size.height - 34)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.55, size.width * 0.55, size.height * 0.58)
      ..quadraticBezierTo(size.width * 0.76, size.height * 0.58, size.width - 34, 36);

    canvas.drawPath(road, roadPaint);
    canvas.drawPath(road, accentPaint);

    for (var i = 0; i < 6; i++) {
      final dx = 24.0 + (i * (size.width / 5.8));
      canvas.drawCircle(
        Offset(dx, 24 + (i.isEven ? 12 : 0)),
        2.5,
        Paint()..color = Colors.white.withValues(alpha: 0.08),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
