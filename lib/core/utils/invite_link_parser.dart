/// Утилита формирования и разбора deep link-ссылок и QR-приглашений в семью.
class InviteLinkParser {
  InviteLinkParser._();

  static const String scheme = 'sambag';
  static const String webHost = String.fromEnvironment(
    'INVITE_WEB_HOST',
    defaultValue: 'sambag.app',
  );
  static final RegExp _codeRegex = RegExp(r'^[A-Za-z0-9]{6}$');
  static final RegExp _embeddedCodeRegex = RegExp(
    r'(?:sambag://(?:join|invite)(?:/|\?code=)|https?://[^/\s]+/(?:join|invite)/|[?&]code=|/(?:join|invite)/)([A-Za-z0-9]{6})\b',
    caseSensitive: false,
  );

  /// Формирует deep link вида `sambag://join?code=XXXXXX`.
  static String buildDeepLink(String inviteCode) {
    final normalized = inviteCode.trim().toUpperCase();
    return '$scheme://join?code=$normalized';
  }

  /// Формирует Universal Link / App Link вида `https://sambag.app/invite/XXXXXX`.
  static String buildUniversalLink(String inviteCode) {
    final normalized = inviteCode.trim().toUpperCase();
    return 'https://$webHost/invite/$normalized';
  }

  /// Извлекает 6-символьный код приглашения из [Uri], если он присутствует и валиден.
  static String? extractInviteCode(Uri uri) {
    final queryCode = uri.queryParameters['code']?.trim();
    if (queryCode != null && _codeRegex.hasMatch(queryCode)) {
      return queryCode.toUpperCase();
    }

    final segments = uri.pathSegments
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final hostLower = uri.host.toLowerCase();
    if ((hostLower == 'join' || hostLower == 'invite') &&
        segments.isNotEmpty &&
        _codeRegex.hasMatch(segments.first)) {
      return segments.first.toUpperCase();
    }

    for (var i = 0; i < segments.length - 1; i++) {
      final seg = segments[i].toLowerCase();
      if ((seg == 'join' || seg == 'invite') &&
          _codeRegex.hasMatch(segments[i + 1])) {
        return segments[i + 1].toUpperCase();
      }
    }

    return null;
  }

  /// Извлекает код приглашения из произвольной строки (чистый код, URL или текст шаринга).
  static String? extractFromRaw(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (_codeRegex.hasMatch(trimmed)) {
      return trimmed.toUpperCase();
    }

    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      final fromUri = extractInviteCode(uri);
      if (fromUri != null) return fromUri;
    }

    final match = _embeddedCodeRegex.firstMatch(trimmed);
    if (match != null && match.groupCount >= 1) {
      final captured = match.group(1);
      if (captured != null && _codeRegex.hasMatch(captured)) {
        return captured.toUpperCase();
      }
    }

    return null;
  }
}
