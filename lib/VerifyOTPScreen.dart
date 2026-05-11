import 'dart:async';

import 'package:auth_test/Details.dart';
import 'package:auth_test/HomePage.dart';
import 'package:auth_test/services/auth_session.dart';
import 'package:auth_test/services/otp_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pinput/pinput.dart';

class _C {
  static const brand = Color(0xFFFF7A18);
  static const brandDark = Color(0xFF10131A);
  static const brandSoft = Color(0xFF2A3142);
  static const accent = Color(0xFFFFC48B);
  static const surface = Color(0xFF171B24);
  static const card = Color(0xFF1D2230);
  static const background = Color(0xFF0B0D12);
  static const ink = Color(0xFFF5F7FB);
  static const muted = Color(0xFF98A1B3);
  static const line = Color(0xFF2A3142);
  static const success = Color(0xFF13A163);
  static const error = Color(0xFFD6455D);
}

class VerifyOTPScreen extends StatefulWidget {
  final String verificationId;
  final String phoneNumber;

  const VerifyOTPScreen({
    Key? key,
    required this.verificationId,
    required this.phoneNumber,
  }) : super(key: key);

  @override
  State<VerifyOTPScreen> createState() => _VerifyOTPScreenState();
}

class _VerifyOTPScreenState extends State<VerifyOTPScreen>
    with TickerProviderStateMixin {
  final TextEditingController _otpController = TextEditingController();

  bool _isLoading = false;
  bool _isVerificationInProgress = false;
  bool _isConnected = true;
  bool _otpComplete = false;
  bool _canResend = false;
  int _remainingTime = 60;

  Timer? _timer;
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;

  late AnimationController _entranceController;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fadeIn =
        CurvedAnimation(parent: _entranceController, curve: Curves.easeOut);
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
    _entranceController.forward();
    _startTimer();
    _checkConnectivity();
    _setupConnectivityListener();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    _connectivitySubscription?.cancel();
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    try {
      final result = await Connectivity().checkConnectivity();
      if (!mounted) return;
      setState(() => _isConnected = result != ConnectivityResult.none);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isConnected = false);
    }
  }

  void _setupConnectivityListener() {
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((result) {
      final connected = result != ConnectivityResult.none;
      if (!mounted) return;
      setState(() => _isConnected = connected);
      _showSnackBar(
        connected ? 'Connection restored' : 'No internet connection',
        isError: !connected,
      );
    });
  }

  void _startTimer() {
    _remainingTime = 60;
    _canResend = false;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_remainingTime > 0) {
          _remainingTime--;
        } else {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  String get _formattedTime {
    final minutes = (_remainingTime / 60).floor();
    final seconds = _remainingTime % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _signInWithOTP() async {
    if (!_isConnected) {
      _showSnackBar('No internet connection', isError: true);
      return;
    }
    if (_isVerificationInProgress) {
      return;
    }
    if (_otpController.text.length != 6) {
      _showSnackBar('Please enter the 6-digit OTP', isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _isVerificationInProgress = true;
    });

    try {
      final result = await OtpService.verifyOtp(
        phoneNumber: widget.phoneNumber,
        code: _otpController.text,
      );
      await AuthSession.persistSignedInUser(
        phoneNumber: result.phoneNumber,
        sessionToken: result.sessionToken,
      );
      if (!mounted) return;
      final nextScreen = result.isNewUser
          ? UserDetailsScreen(phoneNumber: result.phoneNumber)
          : const HomePage();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => nextScreen),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isVerificationInProgress = false;
      });
      _showErrorDialog(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: isError ? _C.error : _C.success,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: _C.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: _C.brandSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: _C.error,
                  size: 32,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Verification failed',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: _C.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  height: 1.6,
                  color: _C.muted,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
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
                    'Try Again',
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

  Future<void> _resendOTP() async {
    if (!_canResend || !_isConnected) {
      if (!_isConnected) {
        _showSnackBar('No internet connection', isError: true);
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      await OtpService.sendOtp(widget.phoneNumber);
      if (!mounted) return;
      _otpController.clear();
      setState(() {
        _isLoading = false;
        _otpComplete = false;
      });
      _startTimer();
      _showSnackBar('OTP resent successfully');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''),
          isError: true);
    }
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
                  _buildOtpCard(),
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Secure sign-in',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Verify your number',
            style: GoogleFonts.playfairDisplay(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter the 6-digit OTP sent to ${widget.phoneNumber}.',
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
            child: const Icon(Icons.lock_person_rounded, color: _C.brand),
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
                  'Enter the latest OTP sent to your mobile',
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

  Widget _buildOtpCard() {
    return Container(
      width: double.infinity,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'One-time password',
            style: GoogleFonts.playfairDisplay(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: _C.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This code helps us verify your account securely.',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: _C.muted,
            ),
          ),
          const SizedBox(height: 18),
          if (!_isConnected) _buildNetworkBanner(),
          _buildTimerCard(),
          const SizedBox(height: 20),
          _buildPinput(),
          const SizedBox(height: 20),
          _buildResendRow(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _otpComplete && !_isLoading ? _signInWithOTP : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.brand,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _C.brand.withValues(alpha: 0.55),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isLoading
                  ? const SpinKitThreeBounce(color: Colors.white, size: 18)
                  : Text(
                      'Verify & Continue',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _C.brandSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_outlined, color: _C.brand),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Never share your OTP with anyone. Our team will never ask for this code.',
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
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: () => _showSnackBar(
                'If you do not receive the code, use resend after the timer ends.',
              ),
              icon: const Icon(Icons.help_outline_rounded),
              label: Text(
                'Need Help?',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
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
              'No internet connection. Please reconnect before verifying.',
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

  Widget _buildTimerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: _C.brandSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _canResend ? Icons.refresh_rounded : Icons.timer_outlined,
              color: _C.brand,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _canResend
                      ? 'You can request a new OTP now'
                      : 'OTP expires soon',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _C.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _canResend
                      ? 'Use resend if you did not receive the code.'
                      : 'Time remaining: $_formattedTime',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: _C.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinput() {
    final baseTheme = PinTheme(
      width: 50,
      height: 56,
      textStyle: GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: _C.ink,
      ),
      decoration: BoxDecoration(
        color: _C.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.line),
      ),
    );

    return Center(
      child: Pinput(
        length: 6,
        controller: _otpController,
        defaultPinTheme: baseTheme,
        focusedPinTheme: baseTheme.copyWith(
          decoration: baseTheme.decoration?.copyWith(
            border: Border.all(color: _C.brand, width: 1.4),
          ),
        ),
        submittedPinTheme: baseTheme.copyWith(
          decoration: baseTheme.decoration?.copyWith(
            color: _C.brandSoft,
            border: Border.all(color: _C.brand.withValues(alpha: 0.4)),
          ),
        ),
        onChanged: (value) => setState(() => _otpComplete = value.length == 6),
        onCompleted: (_) => _signInWithOTP(),
      ),
    );
  }

  Widget _buildResendRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Didn\'t receive it?',
          style: GoogleFonts.poppins(fontSize: 13, color: _C.muted),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: _canResend ? _resendOTP : null,
          child: Text(
            _canResend ? 'Resend OTP' : 'Resend in $_formattedTime',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
