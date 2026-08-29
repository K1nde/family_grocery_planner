import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:family_grocery_planner/core/errors/auth_exception.dart';
import 'package:family_grocery_planner/features/auth/data/email_verification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late EmailVerificationService service;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    service = EmailVerificationService(firestore: fakeFirestore);
  });

  group('EmailVerificationService', () {
    const testEmail = 'user@example.com';

    test('sendVerificationCode generates 6-digit code and saves to firestore', () async {
      final code = await service.sendVerificationCode(email: testEmail);

      expect(code.length, 6);
      expect(int.tryParse(code), isNotNull);

      final doc = await fakeFirestore
          .collection('email_verifications')
          .doc(testEmail)
          .get();

      expect(doc.exists, isTrue);
      expect(doc.data()?['code'], code);
      expect(doc.data()?['email'], testEmail);
      expect(doc.data()?['attempts'], 0);
    });

    test('verifyCode succeeds with correct code and deletes document', () async {
      final code = await service.sendVerificationCode(email: testEmail);

      final result = await service.verifyCode(
        email: testEmail,
        inputCode: code,
      );

      expect(result, isTrue);

      final doc = await fakeFirestore
          .collection('email_verifications')
          .doc(testEmail)
          .get();
      expect(doc.exists, isFalse);
    });

    test('verifyCode throws invalidVerificationCode and increments attempts on wrong code', () async {
      final code = await service.sendVerificationCode(email: testEmail);
      final wrongCode = code == '123456' ? '654321' : '123456';

      await expectLater(
        () => service.verifyCode(email: testEmail, inputCode: wrongCode),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.invalidVerificationCode,
          ),
        ),
      );

      final doc = await fakeFirestore
          .collection('email_verifications')
          .doc(testEmail)
          .get();
      expect(doc.data()?['attempts'], 1);
    });

    test('verifyCode throws tooManyAttempts when maxAttempts exceeded', () async {
      await service.sendVerificationCode(email: testEmail);

      await fakeFirestore
          .collection('email_verifications')
          .doc(testEmail)
          .update({'attempts': 5});

      await expectLater(
        () => service.verifyCode(email: testEmail, inputCode: '123456'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.tooManyAttempts,
          ),
        ),
      );
    });

    test('verifyCode throws expiredVerificationCode when code is expired', () async {
      await service.sendVerificationCode(email: testEmail);

      await fakeFirestore
          .collection('email_verifications')
          .doc(testEmail)
          .update({
        'expiresAt': Timestamp.fromDate(
          DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      });

      await expectLater(
        () => service.verifyCode(email: testEmail, inputCode: '123456'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.expiredVerificationCode,
          ),
        ),
      );
    });

    test('verifyCode throws invalidVerificationCode when document does not exist', () async {
      await expectLater(
        () => service.verifyCode(
          email: 'unknown@example.com',
          inputCode: '123456',
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.invalidVerificationCode,
          ),
        ),
      );
    });
  });
}
