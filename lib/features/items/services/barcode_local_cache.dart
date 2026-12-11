import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/logging/app_logger.dart';
import 'barcode_catalog_service.dart';

/// Persistent device-local cache for barcode catalog lookups backed by
/// [SharedPreferences] with per-source TTL expiration and bounded LRU eviction.
class BarcodeLocalCache {
  BarcodeLocalCache({
    this.prefs,
    this.maxEntries = defaultMaxEntries,
    this.ttl = defaultTtl,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String prefsKey = 'local_barcode_cache_v1';
  static const int defaultMaxEntries = 300;
  static const Duration defaultTtl = Duration(days: 30);
  static const Duration customTtl = Duration(days: 180);

  final SharedPreferences? prefs;
  final int maxEntries;
  final Duration ttl;
  final DateTime Function() _clock;

  Future<SharedPreferences?> _getPrefs() async {
    if (prefs != null) {
      return prefs;
    }
    try {
      return await SharedPreferences.getInstance();
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  static String _normalizeCode(String code) =>
      code.replaceAll(RegExp(r'[\s-]+'), '').trim();

  bool _isExpired(Map<String, dynamic> entry, int nowMs) {
    final cachedAtMs = (entry['cachedAtMs'] as num?)?.toInt();
    if (cachedAtMs == null) {
      return true;
    }
    final effectiveTtl = (entry['source'] == 'Custom') ? customTtl : ttl;
    return nowMs - cachedAtMs > effectiveTtl.inMilliseconds;
  }

  Map<String, Map<String, dynamic>> _readEntries(SharedPreferences prefs) {
    final raw = prefs.getString(prefsKey);
    if (raw == null || raw.isEmpty) {
      return <String, Map<String, dynamic>>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return <String, Map<String, dynamic>>{};
      }
      final result = <String, Map<String, dynamic>>{};
      for (final entry in decoded.entries) {
        if (entry.key is String && entry.value is Map) {
          result[entry.key as String] =
              Map<String, dynamic>.from(entry.value as Map);
        }
      }
      return result;
    } catch (_) {
      return <String, Map<String, dynamic>>{};
    }
  }

  /// Looks up the first fresh cached product matching [candidateCodes].
  Future<BarcodeProductInfo?> get(Iterable<String> candidateCodes) async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      return null;
    }

    final entries = _readEntries(prefs);
    if (entries.isEmpty) {
      return null;
    }

    final nowMs = _clock().millisecondsSinceEpoch;
    final expiredKeys = <String>[];
    for (final item in entries.entries) {
      if (_isExpired(item.value, nowMs)) {
        expiredKeys.add(item.key);
      }
    }
    if (expiredKeys.isNotEmpty) {
      for (final key in expiredKeys) {
        entries.remove(key);
      }
      try {
        await prefs.setString(prefsKey, jsonEncode(entries));
      } catch (_) {}
    }

    for (final rawCode in candidateCodes) {
      final code = _normalizeCode(rawCode);
      if (code.isEmpty) continue;
      final data = entries[code];
      if (data == null) continue;
      final info = BarcodeProductInfo.fromMap(data);
      if (info.name.trim().isNotEmpty) {
        return info;
      }
    }
    return null;
  }

  /// Stores [info] under each normalized key in `{info.barcode, ...keys}`,
  /// evicting expired entries and oldest entries beyond [maxEntries].
  Future<void> put(Iterable<String> keys, BarcodeProductInfo info) async {
    if (maxEntries <= 0 || info.name.trim().isEmpty) {
      return;
    }
    final prefs = await _getPrefs();
    if (prefs == null) {
      return;
    }

    final normalizedKeys = <String>{
      _normalizeCode(info.barcode),
      for (final key in keys) _normalizeCode(key),
    }..removeWhere((k) => k.isEmpty);

    if (normalizedKeys.isEmpty) {
      return;
    }

    final entries = _readEntries(prefs);
    final nowMs = _clock().millisecondsSinceEpoch;

    entries.removeWhere((_, value) => _isExpired(value, nowMs));

    final payload = <String, dynamic>{
      ...info.toJsonMap(),
      'cachedAtMs': nowMs,
    };
    for (final key in normalizedKeys) {
      entries[key] = Map<String, dynamic>.from(payload);
    }

    if (entries.length > maxEntries) {
      final sortedKeys = entries.keys.toList()
        ..sort((a, b) {
          final tsA = (entries[a]?['cachedAtMs'] as num?)?.toInt() ?? 0;
          final tsB = (entries[b]?['cachedAtMs'] as num?)?.toInt() ?? 0;
          return tsA.compareTo(tsB);
        });
      final excess = entries.length - maxEntries;
      for (var i = 0; i < excess; i++) {
        entries.remove(sortedKeys[i]);
      }
    }

    try {
      await prefs.setString(prefsKey, jsonEncode(entries));
    } catch (e) {
      AppLogger.warning(
        'Failed to persist local barcode cache',
        tag: 'BarcodeLocalCache',
        error: e,
      );
    }
  }

  /// Clears all locally cached barcode entries.
  Future<void> clear() async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      return;
    }
    try {
      await prefs.remove(prefsKey);
    } catch (_) {}
  }
}
