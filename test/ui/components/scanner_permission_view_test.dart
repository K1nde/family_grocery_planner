import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:family_grocery_planner/core/currency/app_currency.dart';
import 'package:family_grocery_planner/core/currency/currency_provider.dart';
import 'package:family_grocery_planner/core/utils/app_settings_launcher.dart';
import 'package:family_grocery_planner/l10n/app_localizations.dart';
import 'package:family_grocery_planner/ui/components/media/scanner_permission_view.dart';
import 'package:family_grocery_planner/ui/screens/item_form/controllers/item_form_controller.dart';
import 'package:family_grocery_planner/ui/screens/item_form/widgets/item_form_voice_section.dart';

void main() {
  tearDown(() {
    AppSettingsLauncher.testOpenHandler = null;
  });

  Widget wrapApp(Widget child) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: AppCurrencyScope(
        currency: AppCurrency.usd,
        child: Scaffold(body: Center(child: child)),
      ),
    );
  }

  group('ScannerCameraErrorView & ItemFormVoiceSection permission states', () {
    testWidgets(
      'ScannerCameraErrorView renders compact and standard permission-denied states without overflow and opens settings',
      (tester) async {
        var openCalls = 0;
        AppSettingsLauncher.testOpenHandler = () async {
          openCalls++;
          return true;
        };

        // Compact 135px barcode scanner container
        await tester.pumpWidget(
          wrapApp(
            const SizedBox(
              width: 320,
              height: 135,
              child: ScannerCameraErrorView(
                errorCode: MobileScannerErrorCode.permissionDenied,
                deniedHint:
                    'Allow camera access in Settings, or enter the barcode manually below.',
                compact: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Camera access required'), findsOneWidget);
        expect(find.text('Open Settings'), findsOneWidget);

        await tester.tap(find.text('Open Settings'));
        await tester.pump();
        expect(openCalls, 1);

        // Standard 228x228 QR scanner container
        await tester.pumpWidget(
          wrapApp(
            const SizedBox(
              width: 228,
              height: 228,
              child: ScannerCameraErrorView(
                errorCode: MobileScannerErrorCode.permissionDenied,
                deniedHint:
                    'Allow camera access in Settings to scan a family invite QR code.',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Open Settings'));
        await tester.pump();
        expect(openCalls, 2);
      },
    );

    testWidgets(
      'ItemFormVoiceSection renders inline permission error and Open Settings CTA',
      (tester) async {
        var openCalls = 0;
        AppSettingsLauncher.testOpenHandler = () async {
          openCalls++;
          return true;
        };

        final controller = ItemFormController()
          ..voicePermissionDenied = true
          ..voiceErrorMessage =
              'Microphone access is disabled. Allow microphone and speech recognition in Settings, or type items below.';

        await tester.pumpWidget(
          wrapApp(
            SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ItemFormVoiceSection(controller: controller),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.text(controller.voiceErrorMessage!),
          findsOneWidget,
        );
        expect(find.text('Open Settings'), findsOneWidget);

        await tester.tap(find.text('Open Settings'));
        await tester.pump();
        expect(openCalls, 1);

        controller.dispose();
      },
    );
  });
}
