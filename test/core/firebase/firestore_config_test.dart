import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:family_grocery_planner/core/firebase/firestore_config.dart';

class MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

void main() {
  setUpAll(() {
    registerFallbackValue(const Settings());
  });

  group('firestore_config', () {
    test('buildFirestoreSettings enables persistence and enforces minimum cache size', () {
      final defaultSettings = buildFirestoreSettings();
      expect(defaultSettings.persistenceEnabled, isTrue);
      expect(defaultSettings.cacheSizeBytes, kFirestoreCacheSizeBytes);

      final clamped = buildFirestoreSettings(cacheSizeBytes: 512);
      expect(clamped.persistenceEnabled, isTrue);
      expect(clamped.cacheSizeBytes, kFirestoreMinCacheSizeBytes);

      final unlimited = buildFirestoreSettings(
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      expect(unlimited.persistenceEnabled, isTrue);
      expect(unlimited.cacheSizeBytes, Settings.CACHE_SIZE_UNLIMITED);
    });

    test('configureFirestore applies settings and returns false without throwing on error', () {
      final mockFirestore = MockFirebaseFirestore();
      final applied = configureFirestore(firestore: mockFirestore);

      expect(applied, isTrue);
      final captured =
          verify(() => mockFirestore.settings = captureAny()).captured;
      expect(captured, hasLength(1));
      final appliedSettings = captured.single as Settings;
      expect(appliedSettings.persistenceEnabled, isTrue);
      expect(appliedSettings.cacheSizeBytes, kFirestoreCacheSizeBytes);

      final throwingFirestore = MockFirebaseFirestore();
      when(() => throwingFirestore.settings = any()).thenThrow(
        StateError('Firestore already started'),
      );
      expect(configureFirestore(firestore: throwingFirestore), isFalse);
    });
  });
}
