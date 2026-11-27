import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';

import 'package:family_grocery_planner/core/errors/auth_exception.dart';
import 'package:family_grocery_planner/features/auth/data/auth_service.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUserCredential extends Mock implements UserCredential {}

class MockUser extends Mock implements User {}

class MockAdditionalUserInfo extends Mock implements AdditionalUserInfo {}

class MockGoogleSignIn extends Mock implements GoogleSignIn {}

class MockGoogleSignInAccount extends Mock implements GoogleSignInAccount {}

class MockGoogleSignInAuthentication extends Mock
    implements GoogleSignInAuthentication {}

class FakeAuthCredential extends Fake implements AuthCredential {}

MockUser _buildMockUser({
  required String uid,
  String? email,
  String? displayName,
  String? photoUrl,
}) {
  final user = MockUser();
  when(() => user.uid).thenReturn(uid);
  when(() => user.email).thenReturn(email);
  when(() => user.displayName).thenReturn(displayName);
  when(() => user.photoURL).thenReturn(photoUrl);
  when(() => user.updateDisplayName(any())).thenAnswer((_) async {});
  return user;
}

void main() {
  group('AuthService social auth & profile sync', () {
    late MockFirebaseAuth mockAuth;
    late FakeFirebaseFirestore fakeFirestore;

    setUpAll(() {
      registerFallbackValue(FakeAuthCredential());
    });

    setUp(() {
      mockAuth = MockFirebaseAuth();
      fakeFirestore = FakeFirebaseFirestore();
    });

    test('signInWithGoogle через GoogleSignIn SDK выполняет вход и заполняет профиль', () async {
      final mockGoogleSignIn = MockGoogleSignIn();
      final mockGoogleAccount = MockGoogleSignInAccount();
      final mockGoogleAuth = MockGoogleSignInAuthentication();

      when(() => mockGoogleSignIn.signIn())
          .thenAnswer((_) async => mockGoogleAccount);
      when(() => mockGoogleAccount.displayName).thenReturn('Алексей Смирнов');
      when(() => mockGoogleAccount.authentication)
          .thenAnswer((_) async => mockGoogleAuth);
      when(() => mockGoogleAuth.accessToken).thenReturn('test_access_token');
      when(() => mockGoogleAuth.idToken).thenReturn('test_id_token');

      final user = _buildMockUser(
        uid: 'native_google_uid',
        email: 'alex@gmail.com',
        displayName: null,
      );
      final credential = MockUserCredential();
      when(() => credential.user).thenReturn(user);
      when(() => mockAuth.signInWithCredential(any()))
          .thenAnswer((_) async => credential);

      final service = AuthService(
        auth: mockAuth,
        firestore: fakeFirestore,
        googleSignIn: mockGoogleSignIn,
      );

      final result = await service.signInWithGoogle();

      expect(result, isTrue);
      final snap =
          await fakeFirestore.collection('users').doc('native_google_uid').get();
      expect(snap.exists, isTrue);
      expect(snap.data()!['displayName'], 'Алексей Смирнов');
      expect(snap.data()!['email'], 'alex@gmail.com');
    });

    test('signInWithGoogle использует GoogleAuthProvider и создаёт профиль в Firestore', () async {
      final user = _buildMockUser(
        uid: 'google_uid_1',
        email: 'GoogleUser@Example.com',
        displayName: 'Ivan Petrov',
        photoUrl: 'https://example.com/avatar.png',
      );
      final credential = MockUserCredential();
      when(() => credential.user).thenReturn(user);

      AuthProvider? capturedProvider;
      final service = AuthService(
        auth: mockAuth,
        firestore: fakeFirestore,
        socialAuthRunner: (provider) async {
          capturedProvider = provider;
          return credential;
        },
      );

      final result = await service.signInWithGoogle();

      expect(result, isTrue);
      expect(capturedProvider, isA<GoogleAuthProvider>());

      final snap = await fakeFirestore.collection('users').doc('google_uid_1').get();
      expect(snap.exists, isTrue);
      final data = snap.data()!;
      expect(data['uid'], 'google_uid_1');
      expect(data['email'], 'googleuser@example.com');
      expect(data['displayName'], 'Ivan Petrov');
      expect(data['photoUrl'], 'https://example.com/avatar.png');
      expect(data['familyId'], isNull);
    });

    test('signInWithApple использует AppleAuthProvider и сохраняет имя из первого входа', () async {
      final user = _buildMockUser(
        uid: 'apple_uid_1',
        email: 'apple@privaterelay.appleid.com',
        displayName: null,
      );
      final additionalInfo = MockAdditionalUserInfo();
      when(() => additionalInfo.profile).thenReturn({
        'givenName': 'Anna',
        'familyName': 'Smirnova',
      });

      final credential = MockUserCredential();
      when(() => credential.user).thenReturn(user);
      when(() => credential.additionalUserInfo).thenReturn(additionalInfo);

      AuthProvider? capturedProvider;
      final service = AuthService(
        auth: mockAuth,
        firestore: fakeFirestore,
        socialAuthRunner: (provider) async {
          capturedProvider = provider;
          return credential;
        },
      );

      final result = await service.signInWithApple();

      expect(result, isTrue);
      expect(capturedProvider, isA<AppleAuthProvider>());
      verify(() => user.updateDisplayName('Anna Smirnova')).called(1);

      final snap = await fakeFirestore.collection('users').doc('apple_uid_1').get();
      expect(snap.exists, isTrue);
      expect(snap.data()!['displayName'], 'Anna Smirnova');
      expect(snap.data()!['familyId'], isNull);
    });

    test('отмена входа через Google или Apple возвращает false без ошибки', () async {
      for (final cancelCode in ['web-context-canceled', 'canceled', 'ERROR_ABORTED_BY_USER']) {
        final service = AuthService(
          auth: mockAuth,
          firestore: fakeFirestore,
          socialAuthRunner: (_) async {
            throw FirebaseAuthException(code: cancelCode);
          },
        );

        expect(await service.signInWithGoogle(), isFalse);
        expect(await service.signInWithApple(), isFalse);
      }
    });

    test('ошибка account-exists-with-different-credential маппится в emailAlreadyInUse', () async {
      final service = AuthService(
        auth: mockAuth,
        firestore: fakeFirestore,
        socialAuthRunner: (_) async {
          throw FirebaseAuthException(code: 'account-exists-with-different-credential');
        },
      );

      await expectLater(
        service.signInWithGoogle,
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthErrorCode.emailAlreadyInUse,
          ),
        ),
      );
    });

    test('ensureUserProfile сохраняет familyId и существующий displayName при повторном входе', () async {
      await fakeFirestore.collection('users').doc('existing_uid').set({
        'uid': 'existing_uid',
        'email': 'member@example.com',
        'displayName': 'Мама',
        'familyId': 'family_42',
      });

      final user = _buildMockUser(
        uid: 'existing_uid',
        email: 'member@example.com',
        displayName: 'Google Account Name',
        photoUrl: 'https://example.com/photo.jpg',
      );

      final service = AuthService(
        auth: mockAuth,
        firestore: fakeFirestore,
      );

      await service.ensureUserProfile(user, fallbackName: 'Fallback');

      final snap = await fakeFirestore.collection('users').doc('existing_uid').get();
      final data = snap.data()!;
      expect(data['familyId'], 'family_42');
      expect(data['displayName'], 'Мама');
      expect(data['photoUrl'], 'https://example.com/photo.jpg');
      verifyNever(() => user.updateDisplayName(any()));
    });

    test('ensureUserProfile заполняет пустой displayName из fallbackName', () async {
      await fakeFirestore.collection('users').doc('empty_name_uid').set({
        'uid': 'empty_name_uid',
        'email': 'new@example.com',
        'displayName': '',
        'familyId': 'family_99',
      });

      final user = _buildMockUser(
        uid: 'empty_name_uid',
        email: 'new@example.com',
        displayName: null,
      );

      final service = AuthService(
        auth: mockAuth,
        firestore: fakeFirestore,
      );

      await service.ensureUserProfile(user, fallbackName: 'Дмитрий');

      final snap = await fakeFirestore.collection('users').doc('empty_name_uid').get();
      expect(snap.data()!['familyId'], 'family_99');
      expect(snap.data()!['displayName'], 'Дмитрий');
      verify(() => user.updateDisplayName('Дмитрий')).called(1);
    });

    test('sendPasswordResetEmail нормализует email и пробрасывает FirebaseAuthException', () async {
      when(() => mockAuth.sendPasswordResetEmail(email: any(named: 'email')))
          .thenAnswer((_) async {});

      final service = AuthService(
        auth: mockAuth,
        firestore: fakeFirestore,
      );

      await service.sendPasswordResetEmail(email: '  User@Example.COM ');

      verify(() => mockAuth.sendPasswordResetEmail(email: 'user@example.com'))
          .called(1);

      when(() => mockAuth.sendPasswordResetEmail(email: any(named: 'email')))
          .thenThrow(FirebaseAuthException(code: 'invalid-email'));

      await expectLater(
        service.sendPasswordResetEmail(email: 'bad'),
        throwsA(
          isA<AuthException>()
              .having((e) => e.code, 'code', AuthErrorCode.invalidEmail),
        ),
      );
    });
  });
}
