import 'package:flutter_test/flutter_test.dart';
import 'package:auth_test/services/auth_session.dart';

void main() {
  test('normalizes Indian phone numbers to E.164', () {
    expect(
      AuthSession.normalizeToE164('9876543210'),
      '+919876543210',
    );
    expect(
      AuthSession.firestoreUserId('+919876543210'),
      '9876543210',
    );
  });
}
