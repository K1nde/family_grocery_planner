// lib/features/invite/providers/pending_invite_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kPendingInviteKey = 'pending_invite_code';

/// Invite code, полученный по deep link, пока пользователь не авторизован.
/// UX_FLOWS, flow 2: код сохраняется локально и используется после входа.
class PendingInviteNotifier extends Notifier<String?> {
  int _generation = 0;

  @override
  String? build() {
    // При старте приложения поднимаем сохранённый код, если он был.
    _load();
    return null;
  }

  Future<void> _load() async {
    final loadGen = _generation;
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted || _generation != loadGen) return;
    final code = prefs.getString(_kPendingInviteKey)?.trim().toUpperCase();
    if (code != null && code.isNotEmpty) {
      state = code;
    }
  }

  Future<void> save(String code) async {
    _generation++;
    final normalized = code.trim().toUpperCase();
    state = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPendingInviteKey, normalized);
  }

  Future<void> clear() async {
    _generation++;
    state = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPendingInviteKey);
  }
}

final pendingInviteCodeProvider =
    NotifierProvider<PendingInviteNotifier, String?>(
      PendingInviteNotifier.new,
    );