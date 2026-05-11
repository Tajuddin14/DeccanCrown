import 'dart:async';

import 'package:auth_test/VerifyOTPScreen.dart';
import 'package:auth_test/services/auth_session.dart';
import 'package:auth_test/services/otp_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class _C {
  static const brand = Color(0xFFFF7A18);
  static const brandDark = Color(0xFF10131A);
  static const brandSoft = Color(0xFF2A3142);
  static const accent = Color(0xFFFFC48B);
  static const surface = Color(0xFF171B24);
  static const background = Color(0xFF0B0D12);
  static const card = Color(0xFF1D2230);
  static const ink = Color(0xFFF5F7FB);
  static const muted = Color(0xFF98A1B3);
  static const line = Color(0xFF2A3142);
  static const error = Color(0xFFD6455D);
}

class SendOTPScreen extends StatefulWidget {
  const SendOTPScreen({Key? key}) : super(key: key);

  @override
  State<SendOTPScreen> createState() => _SendOTPScreenState();
}

class _SendOTPScreenState extends State<SendOTPScreen>
    with TickerProviderStateMixin {
  final TextEditingController _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final FocusNode _phoneFocus = FocusNode();

  bool _isLoading = false;
  bool _networkAvailable = true;
  bool _acceptedTerms = false;
  bool _acceptedPrivacyPolicy = false;

  late AnimationController _entranceController;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideUp;

  StreamSubscription<ConnectivityResult>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeIn = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
    _entranceController.forward();
    _checkConnectivity();
    _setupConnectivityListener();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _phoneController.dispose();
    _phoneFocus.dispose();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    try {
      final result = await Connectivity().checkConnectivity();
      if (!mounted) return;
      setState(() => _networkAvailable = result != ConnectivityResult.none);
    } catch (_) {
      if (!mounted) return;
      setState(() => _networkAvailable = false);
    }
  }

  void _setupConnectivityListener() {
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((result) {
      final connected = result != ConnectivityResult.none;
      if (!mounted) return;
      setState(() => _networkAvailable = connected);
    });
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your phone number';
    }
    if (value.length != 10 || !RegExp(r'^[0-9]{10}$').hasMatch(value)) {
      return 'Enter a valid 10-digit number';
    }
    return null;
  }

  bool _validateTermsAndPolicy() {
    if (!_acceptedTerms || !_acceptedPrivacyPolicy) {
      _showErrorSnackbar('Please accept Terms and Privacy Policy to continue');
      return false;
    }
    return true;
  }

  Future<void> _verifyPhone() async {
    if (!_networkAvailable) {
      _showErrorSnackbar('No internet connection');
      return;
    }
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    if (!_validateTermsAndPolicy()) {
      return;
    }

    setState(() => _isLoading = true);
    final phoneNumber =
        AuthSession.normalizeToE164(_phoneController.text.trim());

    try {
      await OtpService.sendOtp(phoneNumber);
      if (!mounted) return;
      setState(() => _isLoading = false);
      _navigateToVerifyScreen(phoneNumber);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showErrorSnackbar(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _navigateToVerifyScreen(String phoneNumber) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            VerifyOTPScreen(verificationId: '', phoneNumber: phoneNumber),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        backgroundColor: _C.error,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  void _showTermsAndConditions() {
    _showLegalSheet(
      title: 'Terms & Conditions',
      icon: Icons.gavel_rounded,
      onAccept: () => setState(() => _acceptedTerms = true),
      items: const [
        'Use your own mobile number to access your account.',
        'OTP access is provided only for account verification.',
        'Do not misuse the app or attempt unauthorized access.',
        'Orders, pricing, and support are subject to brand policies.',
      ],
    );
  }

  void _showPrivacyPolicy() {
    _showLegalSheet(
      title: 'Privacy Policy',
      icon: Icons.privacy_tip_outlined,
      onAccept: () => setState(() => _acceptedPrivacyPolicy = true),
      items: const [
        'We use your phone number to verify and access your account.',
        'Profile details are stored to support orders and delivery.',
        'We do not store your OTP code in the app.',
        'Support requests may use the information you share with us.',
      ],
    );
  }

  void _showLegalSheet({
    required String title,
    required IconData icon,
    required VoidCallback onAccept,
    required List<String> items,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: const BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: _C.line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: _C.brandSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: _C.brand),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: _C.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 6),
                        decoration: const BoxDecoration(
                          color: _C.brand,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            height: 1.6,
                            color: _C.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onAccept();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _C.brand,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Accept',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeIn,
          child: SlideTransition(
            position: _slideUp,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(),
                  const SizedBox(height: 16),
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildFormCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_C.brandDark, _C.brand],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 20,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
              ),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Welcome back',
            style: GoogleFonts.playfairDisplay(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sign in with your mobile number to continue shopping and manage your account.',
            style: GoogleFonts.poppins(
              fontSize: 13,
              height: 1.7,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.line),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _C.brandSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.storefront_rounded, color: _C.brand),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deccan Crown',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: _C.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Selected Guntur delivery locations only',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 11, color: _C.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _C.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Phone verification',
              style: GoogleFonts.playfairDisplay(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: _C.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We will send a 6-digit OTP to your phone.',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: _C.muted,
              ),
            ),
            const SizedBox(height: 22),
            if (!_networkAvailable) _buildNetworkBanner(),
            Text(
              'MOBILE NUMBER',
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: _C.muted,
              ),
            ),
            const SizedBox(height: 10),
            _buildPhoneField(),
            const SizedBox(height: 20),
            _buildConsentRow(
              checked: _acceptedTerms,
              text: 'Terms & Conditions',
              onChanged: (value) =>
                  setState(() => _acceptedTerms = value ?? false),
              onTextTap: _showTermsAndConditions,
            ),
            const SizedBox(height: 12),
            _buildConsentRow(
              checked: _acceptedPrivacyPolicy,
              text: 'Privacy Policy',
              onChanged: (value) =>
                  setState(() => _acceptedPrivacyPolicy = value ?? false),
              onTextTap: _showPrivacyPolicy,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _verifyPhone,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.brand,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _C.brand.withValues(alpha: 0.6),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isLoading
                    ? const SpinKitThreeBounce(color: Colors.white, size: 18)
                    : Text(
                        'Send OTP',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _C.brandSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_outline_rounded, color: _C.brand),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your phone number is used only for account access and order communication.',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        height: 1.6,
                        color: _C.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: TextButton.icon(
                onPressed: () {
                  final uri = Uri(
                    scheme: 'mailto',
                    path: 'support@fashionables.com',
                    queryParameters: {
                      'subject': 'Support Request - Fashionables App',
                    },
                  );
                  launchUrl(uri);
                },
                icon: const Icon(Icons.mail_outline_rounded),
                label: Text(
                  'Contact Support',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: _C.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'No internet connection. Please check your network and try again.',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: _C.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneField() {
    return TextFormField(
      controller: _phoneController,
      focusNode: _phoneFocus,
      validator: _validatePhone,
      keyboardType: TextInputType.phone,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(10),
      ],
      style: GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: _C.ink,
      ),
      decoration: InputDecoration(
        prefixIcon: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Container(
            width: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _C.brandSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '+91',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                color: _C.brand,
              ),
            ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 96),
        hintText: 'Enter 10-digit mobile number',
        hintStyle: GoogleFonts.poppins(color: _C.muted),
        filled: true,
        fillColor: _C.card,
        contentPadding:
            const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _C.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _C.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _C.brand, width: 1.4),
        ),
      ),
    );
  }

  Widget _buildConsentRow({
    required bool checked,
    required String text,
    required ValueChanged<bool?> onChanged,
    required VoidCallback onTextTap,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: checked,
          activeColor: _C.brand,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          onChanged: onChanged,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              children: [
                Text(
                  'I agree to the ',
                  style: GoogleFonts.poppins(fontSize: 13, color: _C.muted),
                ),
                GestureDetector(
                  onTap: onTextTap,
                  child: Text(
                    text,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _C.brand,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
