import 'package:shared_preferences/shared_preferences.dart';

class AuthSession {
  AuthSession._();

  static String? _phoneNumber;
  static String? _sessionToken;
  static bool _isRegistered = false;

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _phoneNumber = _normalizeE164OrNull(prefs.getString('userPhone'));
    _sessionToken = prefs.getString('customerSessionToken');
    _isRegistered = prefs.getBool('isUserRegistered') ?? false;
  }

  static bool get isSignedIn =>
      (_phoneNumber?.isNotEmpty ?? false) && _isRegistered;

  static String? get currentPhoneNumber => _phoneNumber;

  static String? get currentUserDocId =>
      _phoneNumber == null ? null : firestoreUserId(_phoneNumber!);

  static String firestoreUserId(String phoneNumber) {
    final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  static String normalizeToE164(String phoneNumber, {String defaultCountryCode = '+91'}) {
    final trimmed = phoneNumber.trim();
    if (trimmed.startsWith('+')) {
      return '+${trimmed.substring(1).replaceAll(RegExp(r'\D'), '')}';
    }

    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) {
      return '$defaultCountryCode$digits';
    }
    if (digits.length > 10 && digits.startsWith('91')) {
      return '+$digits';
    }
    throw const FormatException('Phone number must be a valid 10-digit Indian mobile number.');
  }

  static Future<void> persistSignedInUser({
    required String phoneNumber,
    String? sessionToken,
  }) async {
    final normalized = normalizeToE164(phoneNumber);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userPhone', normalized);
    await prefs.setBool('isUserRegistered', true);
    if (sessionToken != null && sessionToken.isNotEmpty) {
      await prefs.setString('customerSessionToken', sessionToken);
      _sessionToken = sessionToken;
    }
    _phoneNumber = normalized;
    _isRegistered = true;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isUserRegistered', false);
    await prefs.remove('userPhone');
    await prefs.remove('customerSessionToken');
    _phoneNumber = null;
    _sessionToken = null;
    _isRegistered = false;
  }

  static String? _normalizeE164OrNull(String? phoneNumber) {
    if (phoneNumber == null || phoneNumber.trim().isEmpty) {
      return null;
    }
    try {
      return normalizeToE164(phoneNumber);
    } on FormatException {
      return null;
    }
  }
}
