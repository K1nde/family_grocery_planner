import 'package:cloud_functions/cloud_functions.dart';
import 'package:family_grocery_planner/core/errors/auth_exception.dart';
import 'package:family_grocery_planner/features/auth/data/email_verification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const testEmail = 'User@Example.com';

  group('EmailVerificationService', () {
    test('sendVerificationCode вызывает requestEmailCode с email и локалью', () async {
      String? calledName;
      Map<String, dynamic>? calledData;
      final service = EmailVerificationService(
        caller: (name, data) async {
          calledName = name;
          calledData = data;
          return {'ok': true};
        },
      );

      await service.sendVerificationCode(email: testEmail, languageCode: 'ru');

      expect(calledName, 'requestEmailCode');
      expect(calledData, {'email': 'user@example.com', 'locale': 'ru'});
    });

    test('verifyCode возвращает true, если сервер подтвердил код', () async {
      final service = EmailVerificationService(
        caller: (name, data) async {
          expect(name, 'verifyEmailCode');
          expect(data['code'], '123456');
          return {'verified': true};
        },
      );

      expect(
        await service.verifyCode(email: testEmail, inputCode: ' 123456 '),
        isTrue,
      );
    });

    test('verifyCodeDetailed передаёт password и displayName и возвращает userCreated', () async {
      Map<String, dynamic>? capturedData;
      final service = EmailVerificationService(
        caller: (name, data) async {
          expect(name, 'verifyEmailCode');
          capturedData = data;
          return {'verified': true, 'userCreated': true, 'uid': 'u1'};
        },
      );

      final result = await service.verifyCodeDetailed(
        email: testEmail,
        inputCode: ' 654321 ',
        password: 'secret123',
        displayName: '  Анна  ',
      );

      expect(result.verified, isTrue);
      expect(result.userCreated, isTrue);
      expect(capturedData, {
        'email': 'user@example.com',
        'code': '654321',
        'password': 'secret123',
        'displayName': 'Анна',
      });
    });

    test('клиент не содержит и не принимает код от сервера в ответе отправки', () async {
      final service = EmailVerificationService(
        caller: (name, data) async => {'ok': true},
      );
      // Метод возвращает void: прочитать код через клиентский API невозможно.
      await service.sendVerificationCode(email: testEmail);
    });

    Future<AuthException> errorFor(String code, String? reason) async {
      final service = EmailVerificationService(
        caller: (name, data) async => throw FirebaseFunctionsException(
          message: 'x',
          code: code,
          details: reason == null ? null : {'reason': reason},
        ),
      );
      try {
        await service.verifyCode(email: testEmail, inputCode: '123456');
      } on AuthException catch (e) {
        return e;
      }
      fail('AuthException expected');
    }

    test('маппинг ошибок сервера в AuthErrorCode', () async {
      expect((await errorFor('permission-denied', 'invalid-code')).code,
          AuthErrorCode.invalidVerificationCode);
      expect((await errorFor('failed-precondition', 'code-expired')).code,
          AuthErrorCode.expiredVerificationCode);
      expect((await errorFor('resource-exhausted', 'too-many-attempts')).code,
          AuthErrorCode.tooManyAttempts);
      expect((await errorFor('resource-exhausted', 'resend-too-soon')).code,
          AuthErrorCode.tooManyAttempts);
      expect((await errorFor('already-exists', 'email-already-in-use')).code,
          AuthErrorCode.emailAlreadyInUse);
      expect((await errorFor('invalid-argument', 'invalid-email')).code,
          AuthErrorCode.invalidEmail);
      expect((await errorFor('invalid-argument', 'weak-password')).code,
          AuthErrorCode.weakPassword);
      expect((await errorFor('unavailable', null)).code,
          AuthErrorCode.networkError);
      expect((await errorFor('internal', null)).code, AuthErrorCode.unknown);
    });

    test('сетевое исключение превращается в networkError', () async {
      final service = EmailVerificationService(
        caller: (name, data) async => throw Exception('socket'),
      );
      await expectLater(
        () => service.sendVerificationCode(email: testEmail),
        throwsA(
          isA<AuthException>()
              .having((e) => e.code, 'code', AuthErrorCode.networkError),
        ),
      );
    });
  });
}
