import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';

class OtpVerificationResult {
  const OtpVerificationResult({
    required this.verified,
    required this.phoneNumber,
    required this.isNewUser,
    required this.sessionToken,
  });

  final bool verified;
  final String phoneNumber;
  final bool isNewUser;
  final String sessionToken;
}

class OtpService {
  OtpService._();

  static final FirebaseFunctions _functions = FirebaseFunctions.instance;

  static Future<void> sendOtp(String phoneNumber) async {
    _ensureFirebaseReady();
    try {
      final callable = _functions.httpsCallable('sendCustomOtp');
      await callable.call(<String, dynamic>{'phoneNumber': phoneNumber});
    } on FirebaseFunctionsException catch (error) {
      throw Exception(_messageFromFunctionsError(error));
    }
  }

  static Future<OtpVerificationResult> verifyOtp({
    required String phoneNumber,
    required String code,
  }) async {
    _ensureFirebaseReady();
    try {
      final callable = _functions.httpsCallable('verifyCustomOtp');
      final response = await callable.call(<String, dynamic>{
        'phoneNumber': phoneNumber,
        'code': code,
      });
      final data = Map<String, dynamic>.from(response.data as Map);
      return OtpVerificationResult(
        verified: data['verified'] == true,
        phoneNumber: (data['phoneNumber'] ?? phoneNumber).toString(),
        isNewUser: data['isNewUser'] == true,
        sessionToken: (data['sessionToken'] ?? '').toString(),
      );
    } on FirebaseFunctionsException catch (error) {
      throw Exception(_messageFromFunctionsError(error));
    }
  }

  static void _ensureFirebaseReady() {
    if (Firebase.apps.isNotEmpty) {
      return;
    }
    throw Exception(
      'Firebase is not initialized. Check your Firebase app setup before sending OTP.',
    );
  }

  static String _messageFromFunctionsError(FirebaseFunctionsException error) {
    switch (error.code) {
      case 'failed-precondition':
        return error.message ??
            'OTP backend is missing Twilio configuration. Set the required backend secrets and redeploy Cloud Functions.';
      case 'not-found':
        return 'OTP Cloud Functions were not found. Deploy the Firebase Functions for this project first.';
      case 'unavailable':
        return 'OTP service is currently unreachable. Check your internet connection and Firebase Functions deployment.';
      case 'internal':
        return error.message ??
            'OTP provider failed on the backend. Check Twilio Verify configuration and Firebase Functions logs.';
      case 'invalid-argument':
        return error.message ?? 'The phone number format is invalid.';
      case 'permission-denied':
        return error.message ?? 'OTP verification failed.';
      default:
        return error.message ?? 'Unable to process OTP right now.';
    }
  }
}
