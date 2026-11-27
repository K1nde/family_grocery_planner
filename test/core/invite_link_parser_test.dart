import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/core/utils/invite_link_parser.dart';

void main() {
  group('InviteLinkParser Tests', () {
    test('buildDeepLink нормализует регистр и пробелы кода', () {
      expect(
        InviteLinkParser.buildDeepLink(' ab12cd '),
        'sambag://join?code=AB12CD',
      );
    });

    test('extractInviteCode распознаёт query и path форматы deep link и web URL', () {
      expect(
        InviteLinkParser.extractInviteCode(
          Uri.parse('sambag://join?code=ab12cd'),
        ),
        'AB12CD',
      );
      expect(
        InviteLinkParser.extractInviteCode(
          Uri.parse('sambag://invite/xy89zw'),
        ),
        'XY89ZW',
      );
      expect(
        InviteLinkParser.extractInviteCode(
          Uri.parse('https://sambag.app/join/qwe456'),
        ),
        'QWE456',
      );
      expect(
        InviteLinkParser.extractInviteCode(
          Uri.parse('sambag://join?code=SHORT'),
        ),
        isNull,
      );
    });

    test('extractFromRaw извлекает код из чистого ввода, URL и текста приглашения', () {
      expect(InviteLinkParser.extractFromRaw('  f7g8h9 '), 'F7G8H9');
      expect(
        InviteLinkParser.extractFromRaw('Join our family: sambag://join?code=k1l2m3!'),
        'K1L2M3',
      );
      expect(
        InviteLinkParser.extractFromRaw('https://example.com/invite/z9x8c7'),
        'Z9X8C7',
      );
      expect(InviteLinkParser.extractFromRaw(''), isNull);
      expect(InviteLinkParser.extractFromRaw('no code here'), isNull);
    });
  });
}
