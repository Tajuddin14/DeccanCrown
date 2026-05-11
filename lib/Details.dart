// ignore_for_file: unused_import

import 'package:auth_test/Sarees/Pattu.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:auth_test/HomePage.dart';
import 'package:geocoding/geocoding.dart';
import 'package:location/location.dart' as device_location;
import 'dart:math' as math;

// ─── Global user data ─────────────────────────────────────────────────────────
class UserData {
  static String? phoneNumber;
  static const Map<String, String> gunturLocations = {
    'Arundelpet': '522002',
    'Brodipet': '522002',
    'Lakshmipuram': '522007',
    'Patnam Bazar': '522003',
    'Kothapet': '522001',
    'Nallapadu': '522005',
    'Sitaram Nagar': '522001',
    'Sangadigunta': '522003',
    'Brindavan Gardens': '522006',
    'Vidyanagar': '522007',
  };
  static const List<String> acceptedPinCodes = [
    '522001', '522002', '522003', '522004', '522007',
    '522010', '522017', '522019', '522020', '522034'
  ];
}

// ─── Design Tokens ────────────────────────────────────────────────────────────
class _C {
  static const crimson      = Color(0xFF9B1B3B);
  static const crimsonDeep  = Color(0xFF6D0E28);
  static const rose         = Color(0xFFD4526E);
  static const roseLight    = Color(0xFFF5A0B4);
  static const gold         = Color(0xFFCE9B3A);
  static const goldLight    = Color(0xFFEDD08A);
  static const cream        = Color(0xFFFFF8F0);
  static const parchment    = Color(0xFFFAF4EC);
  static const surface      = Color(0xFFFFFFFF);
  static const inkDark      = Color(0xFF1C0A12);
  static const inkMid       = Color(0xFF5C3D4A);
  static const inkLight     = Color(0xFFAA8A95);
  static const error        = Color(0xFFD63031);
  static const success      = Color(0xFF00B894);
}

class _Gradients {
  static const royal = LinearGradient(
    colors: [_C.crimsonDeep, _C.crimson, _C.rose],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const golden = LinearGradient(
    colors: [_C.gold, _C.goldLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

// ─── Decorative arc painter ───────────────────────────────────────────────────
class _ArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _C.gold.withOpacity(0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (int i = 1; i <= 6; i++) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(size.width, 0), width: i * 80.0, height: i * 80.0),
        math.pi / 2, math.pi / 2, false, paint,
      );
    }
    for (int i = 1; i <= 5; i++) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(0, size.height), width: i * 60.0, height: i * 60.0),
        -math.pi / 2, math.pi / 2, false, paint,
      );
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Screen ───────────────────────────────────────────────────────────────────
class UserDetailsScreen extends StatefulWidget {
  final String phoneNumber;
  UserDetailsScreen({Key? key, required this.phoneNumber}) : super(key: key) {
    UserData.phoneNumber = phoneNumber;
  }
  @override
  _UserDetailsScreenState createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen>
    with TickerProviderStateMixin {
  final _nameController    = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController   = TextEditingController();
  final _pinCodeController = TextEditingController();
  final _gmailController   = TextEditingController();
  final _formKey           = GlobalKey<FormState>();
  final device_location.Location _location = device_location.Location();

  String _gender       = 'Male';
  String? _selectedLocation;
  bool _isLoading      = false;
  bool _isPinCodeValid = true;
  bool _isDetectingLocation = false;

  late AnimationController _entranceController;
  late AnimationController _shimmerController;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;

  @override
  void initState() {
    super.initState();
    _phoneController.text = UserData.phoneNumber ?? widget.phoneNumber;

    _entranceController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    _shimmerController  = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();

    _headerFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _entranceController, curve: const Interval(0.0, 0.5, curve: Curves.easeOut)));
    _headerSlide = Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero).animate(
        CurvedAnimation(parent: _entranceController, curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic)));
    _cardFade = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _entranceController, curve: const Interval(0.3, 0.85, curve: Curves.easeOut)));
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
        CurvedAnimation(parent: _entranceController, curve: const Interval(0.3, 0.85, curve: Curves.easeOutCubic)));

    _entranceController.forward();
    _checkExistingUser();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _shimmerController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _pinCodeController.dispose();
    _gmailController.dispose();
    super.dispose();
  }

  Future<void> _checkExistingUser() async {
    setState(() => _isLoading = true);
    try {
      String phone = UserData.phoneNumber ?? '';
      if (phone.startsWith('+91')) phone = phone.substring(3);
      final docId = phone.replaceAll(RegExp(r'[^\w]'), '');
      final doc = await FirebaseFirestore.instance.collection('users').doc(docId).get();
      if (doc.exists) {
        final d = doc.data() as Map<String, dynamic>;
        setState(() {
          _nameController.text    = d['name']    ?? '';
          final savedAddress = (d['address'] ?? '').toString();
          final savedAddressLine = (d['addressLine'] ?? '').toString();
          final savedArea = (d['area'] ?? '').toString();
          final savedPin = (d['pinCode'] ?? '').toString();
          final matchedArea = UserData.gunturLocations.containsKey(savedArea)
              ? savedArea
              : UserData.gunturLocations.keys.cast<String?>().firstWhere(
                  (location) =>
                      location != null &&
                      savedAddress.toLowerCase().contains(location.toLowerCase()),
                  orElse: () => null,
                );
          _selectedLocation = matchedArea;
          _addressController.text = savedAddressLine.isNotEmpty
              ? savedAddressLine
              : matchedArea == null
                  ? savedAddress
                  : savedAddress
                      .replaceAll(RegExp(',?\\s*${RegExp.escape(matchedArea)}', caseSensitive: false), '')
                      .trim();
          _pinCodeController.text = savedPin;
          _gmailController.text   = d['gmail']   ?? '';
          _gender                 = d['gender']  ?? 'Male';
          _isPinCodeValid = UserData.acceptedPinCodes.contains(_pinCodeController.text);
        });
      }
    } catch (e) {
      debugPrint('Error checking existing user: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _submitDetails() async {
    if (!_formKey.currentState!.validate()) return;
    if (!UserData.acceptedPinCodes.contains(_pinCodeController.text)) {
      _showErrorDialog('Sorry, we currently do not deliver to this pin code.');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final addressLine = _addressController.text.trim();
      final area = _selectedLocation ?? '';
      await saveUserDetails(
        name:        _nameController.text.trim(),
        phoneNumber: UserData.phoneNumber!,
        address:     area.isEmpty ? addressLine : '$addressLine, $area',
        addressLine: addressLine,
        area:        area,
        pinCode:     _pinCodeController.text.trim(),
        gmail:       _gmailController.text.trim(),
        gender:      _gender,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Text('Profile saved!', style: GoogleFonts.lato(fontWeight: FontWeight.w700)),
        ]),
        backgroundColor: _C.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
      ));
      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
              (route) => false,
        );
      }
    } catch (e) {
      _showErrorDialog('Failed to submit details: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: _C.cream,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: _C.error.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(Icons.error_outline_rounded, color: _C.error, size: 32),
            ),
            const SizedBox(height: 16),
            Text('Something went wrong',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 20, fontWeight: FontWeight.w700, color: _C.inkDark)),
            const SizedBox(height: 10),
            Text(message,
                textAlign: TextAlign.center,
                style: GoogleFonts.lato(fontSize: 13, color: _C.inkMid, height: 1.6)),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: _Gradients.royal,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: _C.crimson.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Center(child: Text('Okay',
                    style: GoogleFonts.lato(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white))),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) return null;
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value))
      return 'Please enter a valid email address';
    return null;
  }

  String? _validatePinCode(String? value) {
    if (value == null || value.isEmpty) return 'Pin code is required';
    if (value.length != 6) return 'Pin code must be 6 digits';
    if (!UserData.acceptedPinCodes.contains(value)) return 'We don\'t deliver to this pin code';
    return null;
  }

  String? _validateLocation(String? value) {
    if (value == null || value.isEmpty) return 'Please select a Guntur location';
    if (!UserData.gunturLocations.containsKey(value)) {
      return 'Only Guntur locations are supported right now';
    }
    return null;
  }

  String? _validateAddressLine(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full delivery address';
    }
    if (value.trim().length < 8) {
      return 'Add house, street, or landmark details';
    }
    return null;
  }

  void _selectLocation(String location) {
    setState(() {
      _selectedLocation = location;
      _pinCodeController.text = UserData.gunturLocations[location] ?? '';
      _isPinCodeValid = true;
    });
  }

  String? _matchGunturLocation(Placemark place) {
    final values = <String>{
      (place.subLocality ?? '').toLowerCase().trim(),
      (place.locality ?? '').toLowerCase().trim(),
      (place.subAdministrativeArea ?? '').toLowerCase().trim(),
      (place.street ?? '').toLowerCase().trim(),
      (place.name ?? '').toLowerCase().trim(),
    }..removeWhere((value) => value.isEmpty);

    final isGuntur = values.any((value) => value.contains('guntur'));
    if (!isGuntur) {
      return null;
    }

    const aliases = <String, List<String>>{
      'Arundelpet': ['arundelpet'],
      'Brodipet': ['brodipet'],
      'Lakshmipuram': ['lakshmipuram'],
      'Patnam Bazar': ['patnam bazar', 'patnambazar'],
      'Kothapet': ['kothapet'],
      'Nallapadu': ['nallapadu'],
      'Sitaram Nagar': ['sitaram nagar', 'sitaramnagar'],
      'Sangadigunta': ['sangadigunta'],
      'Brindavan Gardens': ['brindavan gardens', 'brindavangardens'],
      'Vidyanagar': ['vidyanagar'],
    };

    for (final entry in aliases.entries) {
      final matched = entry.value.any(
        (alias) => values.any((value) => value.contains(alias)),
      );
      if (matched) {
        return entry.key;
      }
    }

    return null;
  }

  Future<void> _useCurrentLocation() async {
    FocusScope.of(context).unfocus();
    setState(() => _isDetectingLocation = true);

    try {
      var serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          _showErrorDialog('Location services are off. Turn them on to detect your Guntur area.');
          return;
        }
      }

      var permission = await _location.hasPermission();
      if (permission == device_location.PermissionStatus.denied) {
        permission = await _location.requestPermission();
      }

      if (permission != device_location.PermissionStatus.granted &&
          permission != device_location.PermissionStatus.grantedLimited) {
        _showErrorDialog('Location permission is required to auto-detect your service area.');
        return;
      }

      final locationData = await _location.getLocation();
      final latitude = locationData.latitude;
      final longitude = locationData.longitude;

      if (latitude == null || longitude == null) {
        _showErrorDialog('We could not read your current location. Please try again.');
        return;
      }

      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isEmpty) {
        _showErrorDialog('We could not identify your area from the current location.');
        return;
      }

      final matchedLocation = placemarks
          .map(_matchGunturLocation)
          .whereType<String>()
          .cast<String?>()
          .firstWhere((value) => value != null, orElse: () => null);

      if (matchedLocation == null) {
        _showErrorDialog(
          'We currently serve only selected Guntur areas. Your current location is outside our supported zones.',
        );
        return;
      }

      _selectLocation(matchedLocation);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Current location matched to $matchedLocation',
            style: GoogleFonts.lato(fontWeight: FontWeight.w700),
          ),
          backgroundColor: _C.success,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
    } catch (e) {
      _showErrorDialog('Unable to detect your location right now. Please try again. Error: $e');
    } finally {
      if (mounted) {
        setState(() => _isDetectingLocation = false);
      }
    }
  }

  void _showLocationPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: _C.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _C.inkLight.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Choose your Guntur area',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: _C.inkDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'We currently accept orders only from selected Guntur localities.',
                  style: GoogleFonts.lato(fontSize: 13, color: _C.inkLight),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: UserData.gunturLocations.entries.map(
                      (entry) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          _selectedLocation == entry.key
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: _selectedLocation == entry.key ? _C.crimson : _C.inkLight,
                        ),
                        title: Text(
                          entry.key,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _C.inkDark,
                          ),
                        ),
                        subtitle: Text(
                          'Guntur - ${entry.value}',
                          style: GoogleFonts.lato(fontSize: 12, color: _C.inkLight),
                        ),
                        onTap: () {
                          _selectLocation(entry.key);
                          Navigator.pop(context);
                        },
                      ),
                    ).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPinCodesDrawer() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: _C.cream,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Handle
          Center(child: Container(
            width: 40, height: 4,
            decoration: BoxDecoration(color: _C.inkLight.withOpacity(0.3), borderRadius: BorderRadius.circular(2)),
          )),
          const SizedBox(height: 20),
          // Header
          Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: _Gradients.royal,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: _C.crimson.withOpacity(0.25), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 14),
            Expanded(child: Text('Delivery Areas',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 22, fontWeight: FontWeight.w700, color: _C.inkDark))),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _C.inkLight.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.close_rounded, size: 18, color: _C.inkMid),
              ),
            ),
          ]),
          const SizedBox(height: 6),
          Text('We deliver to these Guntur pin codes',
              style: GoogleFonts.lato(fontSize: 13, color: _C.inkLight)),
          const SizedBox(height: 4),
          Divider(color: _C.gold.withOpacity(0.25), height: 24),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: UserData.acceptedPinCodes.map((code) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _C.crimson.withOpacity(0.07),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _C.crimson.withOpacity(0.2)),
              ),
              child: Text(code,
                  style: GoogleFonts.lato(
                      color: _C.crimson, fontWeight: FontWeight.w700, fontSize: 13)),
            )).toList(),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _C.gold.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _C.gold.withOpacity(0.2)),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: _C.gold.withOpacity(0.15), shape: BoxShape.circle),
                child: const Icon(Icons.info_outline_rounded, color: _C.gold, size: 14),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(
                'If your pin code is not listed, we are not yet delivering to your area.',
                style: GoogleFonts.lato(fontSize: 12, color: _C.inkMid, height: 1.5),
              )),
            ]),
          ),
        ]),
      ),
    );
  }

  // ── BUILD ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: _C.cream,
      body: Stack(children: [
        // Decorative background
        Positioned.fill(child: CustomPaint(painter: _ArcPainter())),

        // Loading overlay
        if (_isLoading) _buildLoadingOverlay(),

        if (!_isLoading)
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(children: [
                // Header
                FadeTransition(
                  opacity: _headerFade,
                  child: SlideTransition(position: _headerSlide, child: _buildHeader(size)),
                ),
                // Form card
                FadeTransition(
                  opacity: _cardFade,
                  child: SlideTransition(position: _cardSlide, child: _buildFormCard()),
                ),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: _C.cream,
      child: SafeArea(
        child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedBuilder(
            animation: _shimmerController,
            builder: (_, child) => Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [_C.rose, _C.crimsonDeep]),
                boxShadow: [BoxShadow(
                  color: _C.crimson.withOpacity(0.3 + 0.15 * math.sin(_shimmerController.value * 2 * math.pi)),
                  blurRadius: 24 + 12 * math.sin(_shimmerController.value * 2 * math.pi),
                  spreadRadius: 2,
                )],
              ),
              child: child,
            ),
            child: const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)),
          ),
          const SizedBox(height: 24),
          Text('Saving your profile…',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 20, fontWeight: FontWeight.w700, color: _C.inkDark)),
          const SizedBox(height: 6),
          Text('Just a moment', style: GoogleFonts.lato(fontSize: 13, color: _C.inkLight)),
        ])),
      ),
    );
  }

  Widget _buildHeader(Size size) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      decoration: const BoxDecoration(
        gradient: _Gradients.royal,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Back button
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(height: 24),
        // Avatar placeholder
        AnimatedBuilder(
          animation: _shimmerController,
          builder: (_, child) => Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.15),
              border: Border.all(color: _C.gold.withOpacity(0.5), width: 2),
              boxShadow: [BoxShadow(
                color: _C.gold.withOpacity(0.15 + 0.08 * math.sin(_shimmerController.value * 2 * math.pi)),
                blurRadius: 20, spreadRadius: 2,
              )],
            ),
            child: child,
          ),
          child: const Center(child: Icon(Icons.person_outline_rounded, color: Colors.white, size: 32)),
        ),
        const SizedBox(height: 16),
        Text('Complete Your Profile',
            style: GoogleFonts.cormorantGaramond(
                fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        // Gold divider ornament
        Row(children: [
          Container(width: 24, height: 1, color: _C.goldLight.withOpacity(0.5)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text('✦', style: TextStyle(color: _C.goldLight, fontSize: 9)),
          ),
          Container(width: 24, height: 1, color: _C.goldLight.withOpacity(0.5)),
        ]),
        const SizedBox(height: 8),
        Text('Tell us a little about yourself to get started',
            style: GoogleFonts.lato(fontSize: 13, color: _C.roseLight.withOpacity(0.85), height: 1.4)),
      ]),
    );
  }

  Widget _buildFormCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: _C.inkDark.withOpacity(0.08), blurRadius: 40, offset: const Offset(0, 12)),
          BoxShadow(color: _C.crimson.withOpacity(0.04), blurRadius: 60, offset: const Offset(0, 24)),
        ],
        border: Border.all(color: _C.gold.withOpacity(0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Section label
            _sectionLabel('PERSONAL INFORMATION'),
            const SizedBox(height: 20),

            _buildField(
              controller: _nameController,
              label: 'Full Name',
              icon: Icons.person_outline_rounded,
              validator: (v) => v == null || v.isEmpty ? 'Name is required' : null,
            ),

            _buildPhoneField(),

            _buildLocationField(),

            _buildField(
              controller: _addressController,
              label: 'House / Street / Landmark',
              icon: Icons.home_work_outlined,
              maxLines: 2,
              validator: _validateAddressLine,
            ),

            _buildPinCodeField(),

            _buildField(
              controller: _gmailController,
              label: 'Email Address (optional)',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
            ),

            const SizedBox(height: 8),
            _sectionLabel('GENDER'),
            const SizedBox(height: 14),
            _buildGenderRow(),

            const SizedBox(height: 32),
            _buildSubmitButton(),
          ]),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(text,
      style: GoogleFonts.lato(
          fontSize: 10, fontWeight: FontWeight.w900,
          color: _C.inkLight, letterSpacing: 1.5));

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: GoogleFonts.lato(fontSize: 15, fontWeight: FontWeight.w600, color: _C.inkDark),
        validator: validator,
        decoration: _inputDeco(label: label, icon: icon),
      ),
    );
  }

  Widget _buildPhoneField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: _phoneController,
        readOnly: true,
        style: GoogleFonts.lato(fontSize: 15, fontWeight: FontWeight.w600, color: _C.inkMid),
        decoration: _inputDeco(
          label: 'Mobile Number',
          icon: Icons.phone_outlined,
          suffix: Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _C.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _C.success.withOpacity(0.3)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.verified_rounded, color: _C.success, size: 13),
              const SizedBox(width: 4),
              Text('Verified', style: GoogleFonts.lato(fontSize: 11, color: _C.success, fontWeight: FontWeight.w700)),
            ]),
          ),
          fillColor: const Color(0xFFF7F7F7),
        ),
      ),
    );
  }

  Widget _buildLocationField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            key: ValueKey(_selectedLocation),
            initialValue: _selectedLocation ?? '',
            readOnly: true,
            validator: _validateLocation,
            onTap: _showLocationPicker,
            style: GoogleFonts.lato(fontSize: 15, fontWeight: FontWeight.w600, color: _C.inkDark),
            decoration: _inputDeco(
              label: 'Guntur location',
              icon: Icons.location_city_outlined,
              suffix: GestureDetector(
                onTap: _showLocationPicker,
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _C.crimson.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.keyboard_arrow_down_rounded, color: _C.crimson, size: 18),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _C.crimson.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _C.crimson.withOpacity(0.12)),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _C.crimson.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.edit_location_alt_outlined, color: _C.crimson, size: 17),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Choose your delivery locality manually, then enter the full address below.',
                    style: GoogleFonts.lato(
                      fontSize: 11.8,
                      fontWeight: FontWeight.w700,
                      color: _C.inkDark,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinCodeField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextFormField(
          controller: _pinCodeController,
          style: GoogleFonts.lato(fontSize: 15, fontWeight: FontWeight.w600, color: _C.inkDark),
          keyboardType: TextInputType.number,
          readOnly: true,
          inputFormatters: [
            LengthLimitingTextInputFormatter(6),
            FilteringTextInputFormatter.digitsOnly,
          ],
          validator: _validatePinCode,
          onChanged: (v) => setState(() => _isPinCodeValid = UserData.acceptedPinCodes.contains(v)),
          decoration: _inputDeco(
            label: 'Pin Code',
            icon: Icons.location_on_outlined,
            suffix: GestureDetector(
              onTap: _showPinCodesDrawer,
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _C.crimson.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.info_outline_rounded, color: _C.crimson, size: 16),
              ),
            ),
          ),
        ),
        if (_pinCodeController.text.length == 6 && !_isPinCodeValid)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange.shade600, size: 15),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  'We don\'t deliver here yet. Tap ⓘ to see available areas.',
                  style: GoogleFonts.lato(fontSize: 12, color: Colors.orange.shade700, height: 1.4),
                )),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _buildGenderRow() {
    final options = <Map<String, dynamic>>[
      {'value': 'Male',   'icon': Icons.male_rounded},
      {'value': 'Female', 'icon': Icons.female_rounded},
      {'value': 'Other',  'icon': Icons.people_outline_rounded},
    ];
    return Row(
      children: options.asMap().entries.map((entry) {
        final i = entry.key;
        final opt = entry.value;
        final selected = _gender == opt['value'];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
            child: GestureDetector(
              onTap: () => setState(() => _gender = opt['value']),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: selected ? _Gradients.royal : null,
                  color: selected ? null : const Color(0xFFFAF7F4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? Colors.transparent : _C.gold.withOpacity(0.2),
                  ),
                  boxShadow: selected ? [
                    BoxShadow(color: _C.crimson.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))
                  ] : [],
                ),
                child: Column(children: [
                  Icon(opt['icon'] as IconData,
                      color: selected ? Colors.white : _C.inkLight, size: 22),
                  const SizedBox(height: 6),
                  Text(opt['value'] as String,
                      style: GoogleFonts.lato(
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                          color: selected ? Colors.white : _C.inkMid)),
                ]),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: _submitDetails,
      child: Container(
        width: double.infinity,
        height: 58,
        decoration: BoxDecoration(
          gradient: _Gradients.royal,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: _C.crimson.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8)),
            BoxShadow(color: _C.crimsonDeep.withOpacity(0.2), blurRadius: 40, offset: const Offset(0, 16)),
          ],
        ),
        child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Text('Save Profile',
              style: GoogleFonts.lato(
                  fontSize: 16, fontWeight: FontWeight.w900,
                  color: Colors.white, letterSpacing: 0.8)),
        ])),
      ),
    );
  }

  // ── Shared input decoration ────────────────────────────────────────────────
  InputDecoration _inputDeco({
    required String label,
    required IconData icon,
    Widget? suffix,
    Color? fillColor,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.lato(fontSize: 13, color: _C.inkLight),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 14, right: 10),
        child: Icon(icon, color: _C.crimson, size: 19),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      suffixIcon: suffix,
      filled: true,
      fillColor: fillColor ?? const Color(0xFFFAF7F4),
      contentPadding: const EdgeInsets.symmetric(vertical: 17, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _C.gold.withOpacity(0.2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _C.gold.withOpacity(0.2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _C.crimson, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _C.error.withOpacity(0.6)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _C.error, width: 1.8),
      ),
      errorStyle: GoogleFonts.lato(fontSize: 11, color: _C.error),
    );
  }
}

// ─── Firebase logic — unchanged ───────────────────────────────────────────────
Future<void> saveUserDetails({
  required String name,
  required String phoneNumber,
  required String address,
  required String addressLine,
  required String area,
  required String pinCode,
  required String gmail,
  required String gender,
}) async {
  try {
    String phoneDocId = phoneNumber.replaceAll(RegExp(r'[^\w]'), '');
    if (phoneDocId.startsWith('91') && phoneDocId.length > 10) {
      phoneDocId = phoneDocId.substring(2);
    }

    final userDocRef = FirebaseFirestore.instance.collection('users').doc(phoneDocId);
    final docSnapshot = await userDocRef.get();

    final userData = {
      'name':        name,
      'phone':       phoneNumber,
      'address':     address,
      'addressLine': addressLine,
      'area':        area,
      'pinCode':     pinCode,
      'gmail':       gmail,
      'gender':      gender,
      'lastUpdated': FieldValue.serverTimestamp(),
    };

    if (!docSnapshot.exists) {
      userData['createdAt'] = FieldValue.serverTimestamp();
      WriteBatch batch = FirebaseFirestore.instance.batch();
      batch.set(userDocRef, userData);

      final orders = userDocRef.collection('Orders').doc('init');
      batch.set(orders, {'initialized': true, 'createdAt': FieldValue.serverTimestamp()});

      final cart = userDocRef.collection('cart').doc('init');
      batch.set(cart, {'initialized': true, 'createdAt': FieldValue.serverTimestamp()});

      await batch.commit();
    } else {
      await userDocRef.update(userData);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isUserRegistered', true);
    await prefs.setString('userPhone', phoneNumber);
  } catch (e) {
    throw Exception('Failed to save user details: $e');
  }
}

getCurrentUserPhone() async => UserData.phoneNumber;
