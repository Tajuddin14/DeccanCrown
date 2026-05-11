class PaymentConfig {
  static const String _razorpayKeyId =
      String.fromEnvironment(
        'RAZORPAY_KEY_ID',
        defaultValue: 'rzp_test_ezZiAOBKUp98u3',
      );

  static String? get razorpayKeyId {
    if (_razorpayKeyId.trim().isEmpty) {
      return null;
    }
    return _razorpayKeyId.trim();
  }

  static bool get hasConfiguredRazorpayKey =>
      razorpayKeyId != null &&
      (razorpayKeyId!.startsWith('rzp_test_') ||
          razorpayKeyId!.startsWith('rzp_live_'));

  static bool get isLiveKey =>
      razorpayKeyId != null && razorpayKeyId!.startsWith('rzp_live_');
}
