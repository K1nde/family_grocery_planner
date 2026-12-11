import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/logging/app_logger.dart';
import 'item_image_storage_service.dart';

typedef ItemImageFirestoreUpdater = Future<void> Function({
  required String familyId,
  required String itemId,
  required String imageUrl,
});

/// Офлайн-очередь отложенной загрузки фото товаров в Firebase Storage.
///
/// Гарантирует, что локальные пути файловой системы (`/tmp/...`, `file://...`)
/// никогда не попадают в Firestore: сжатые байты сохраняются во внутреннее
/// постоянное хранилище приложения и загружаются в облако при восстановлении сети.
class PendingItemImageQueue {
  PendingItemImageQueue({
    ItemImageStorageService? storageService,
    Future<Directory> Function()? supportDirProvider,
    ItemImageFirestoreUpdater? itemImageUpdater,
    FirebaseFirestore? firestore,
    SharedPreferences? prefs,
    DateTime Function()? clock,
  })  : _storageService = storageService ?? ItemImageStorageService(),
        _supportDirProvider =
            supportDirProvider ?? getApplicationSupportDirectory,
        _itemImageUpdater = itemImageUpdater,
        _firestore = firestore,
        _prefs = prefs,
        _clock = clock ?? DateTime.now;

  static const String prefsKey = 'pending_item_image_uploads_v1';
  static const String _stagingFolderName = 'pending_item_uploads';
  static final RegExp _safeSegmentRegex = RegExp(r'[^A-Za-z0-9_-]');

  final ItemImageStorageService _storageService;
  final Future<Directory> Function() _supportDirProvider;
  final ItemImageFirestoreUpdater? _itemImageUpdater;
  final FirebaseFirestore? _firestore;
  SharedPreferences? _prefs;
  final DateTime Function() _clock;

  bool _isFlushing = false;
  bool _flushPending = false;
  Future<void> _queueLock = Future<void>.value();

  Future<T> _runSerialized<T>(Future<T> Function() action) {
    final previous = _queueLock;
    final completer = Completer<void>();
    _queueLock = completer.future;
    return previous.then((_) => action()).whenComplete(completer.complete);
  }

  /// Возвращает `true`, если [url] является сетевым `http://` или `https://` URL.
  /// Локальные пути (`/tmp/...`, `file://...`, `content://...`) возвращают `false`.
  static bool isRemoteImageUrl(String? url) {
    final trimmed = url?.trim() ?? '';
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  Future<SharedPreferences> _getPrefs() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<List<_PendingImageUploadEntry>> _loadEntries() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(prefsKey);
      if (raw == null || raw.isEmpty) return <_PendingImageUploadEntry>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <_PendingImageUploadEntry>[];
      return decoded
          .whereType<Map>()
          .map(
            (m) => _PendingImageUploadEntry.fromMap(
              Map<String, dynamic>.from(m),
            ),
          )
          .where(
            (e) =>
                e.familyId.isNotEmpty &&
                e.itemId.isNotEmpty &&
                e.filePath.isNotEmpty,
          )
          .toList();
    } catch (e) {
      AppLogger.warning(
        'Failed to read pending item image queue',
        tag: 'PendingItemImageQueue',
        error: e,
      );
      return <_PendingImageUploadEntry>[];
    }
  }

  Future<void> _saveEntries(List<_PendingImageUploadEntry> entries) async {
    try {
      final prefs = await _getPrefs();
      if (entries.isEmpty) {
        await prefs.remove(prefsKey);
      } else {
        await prefs.setString(
          prefsKey,
          jsonEncode(entries.map((e) => e.toMap()).toList(growable: false)),
        );
      }
    } catch (e) {
      AppLogger.warning(
        'Failed to save pending item image queue',
        tag: 'PendingItemImageQueue',
        error: e,
      );
    }
  }

  Future<void> _deleteFileIfExists(String path) async {
    if (kIsWeb || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  String _sanitizeSegment(String raw) {
    final cleaned = raw.trim().replaceAll(_safeSegmentRegex, '_');
    return cleaned.isEmpty ? 'item' : cleaned;
  }

  /// Помещает фото товара в постоянное локальное хранилище и запускает фоновую отправку.
  Future<void> enqueue({
    required String familyId,
    required String itemId,
    required Uint8List bytes,
    bool triggerFlush = true,
  }) async {
    if (kIsWeb) return;
    final cleanFamilyId = familyId.trim();
    final cleanItemId = itemId.trim();
    if (cleanFamilyId.isEmpty ||
        cleanItemId.isEmpty ||
        bytes.isEmpty ||
        bytes.lengthInBytes > ItemImageStorageService.maxUploadBytes) {
      return;
    }

    var staged = false;
    await _runSerialized(() async {
      try {
        final supportDir = await _supportDirProvider();
        final stagingDir = Directory(
          '${supportDir.path}${Platform.pathSeparator}$_stagingFolderName',
        );
        await stagingDir.create(recursive: true);

        final ts = _clock().millisecondsSinceEpoch;
        final fileName =
            '${_sanitizeSegment(cleanFamilyId)}_${_sanitizeSegment(cleanItemId)}_$ts.jpg';
        final filePath =
            '${stagingDir.path}${Platform.pathSeparator}$fileName';
        await File(filePath).writeAsBytes(bytes, flush: true);

        final entries = await _loadEntries();
        final nextEntries = <_PendingImageUploadEntry>[];
        for (final existing in entries) {
          if (existing.familyId == cleanFamilyId &&
              existing.itemId == cleanItemId) {
            if (existing.filePath != filePath) {
              await _deleteFileIfExists(existing.filePath);
            }
          } else {
            nextEntries.add(existing);
          }
        }
        nextEntries.add(
          _PendingImageUploadEntry(
            familyId: cleanFamilyId,
            itemId: cleanItemId,
            filePath: filePath,
            createdAtMs: ts,
          ),
        );
        await _saveEntries(nextEntries);
        staged = true;
      } catch (e) {
        AppLogger.warning(
          'Failed to stage pending item image',
          tag: 'PendingItemImageQueue',
          error: e,
        );
      }
    });

    if (staged && triggerFlush) {
      unawaited(flush());
    }
  }

  /// Удаляет отложенную загрузку для товара (например, при удалении товара или его фото).
  Future<void> removeForItem({
    required String familyId,
    required String itemId,
  }) async {
    final cleanFamilyId = familyId.trim();
    final cleanItemId = itemId.trim();
    if (cleanFamilyId.isEmpty || cleanItemId.isEmpty) return;

    await _runSerialized(() async {
      final entries = await _loadEntries();
      var changed = false;
      final remaining = <_PendingImageUploadEntry>[];
      for (final entry in entries) {
        if (entry.familyId == cleanFamilyId && entry.itemId == cleanItemId) {
          changed = true;
          await _deleteFileIfExists(entry.filePath);
        } else {
          remaining.add(entry);
        }
      }
      if (changed) {
        await _saveEntries(remaining);
      }
    });
  }

  Future<void> _updateItemImageInFirestore({
    required String familyId,
    required String itemId,
    required String imageUrl,
  }) async {
    final customUpdater = _itemImageUpdater;
    if (customUpdater != null) {
      await customUpdater(
        familyId: familyId,
        itemId: itemId,
        imageUrl: imageUrl,
      );
      return;
    }

    final db = _firestore ?? FirebaseFirestore.instance;
    await db
        .collection('families')
        .doc(familyId)
        .collection('items')
        .doc(itemId)
        .update({
      'imageUrl': imageUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Пытается загрузить все отложенные фото в Storage и обновить документы в Firestore.
  /// Возвращает количество успешно обработанных записей.
  Future<int> flush() async {
    if (kIsWeb || !_storageService.isAvailable) {
      return 0;
    }
    if (_isFlushing) {
      _flushPending = true;
      return 0;
    }
    _isFlushing = true;
    var uploadedCount = 0;

    try {
      do {
        _flushPending = false;
        final snapshot = await _loadEntries();
        for (final entry in snapshot) {
          // Проверяем, что запись не была отменена/заменена во время прохода.
          final latestBefore = await _loadEntries();
          final stillValid = latestBefore.any(
            (e) =>
                e.familyId == entry.familyId &&
                e.itemId == entry.itemId &&
                e.filePath == entry.filePath,
          );
          if (!stillValid) continue;

          final file = File(entry.filePath);
          if (!await file.exists()) {
            await _removeEntryIfSameFile(entry);
            continue;
          }

          final Uint8List bytes;
          try {
            bytes = await file.readAsBytes();
          } catch (_) {
            continue;
          }
          if (bytes.isEmpty ||
              bytes.lengthInBytes > ItemImageStorageService.maxUploadBytes) {
            await _deleteFileIfExists(entry.filePath);
            await _removeEntryIfSameFile(entry);
            continue;
          }

          final uploadedUrl = await _storageService.uploadItemThumbnail(
            familyId: entry.familyId,
            bytes: bytes,
          );
          if (uploadedUrl == null || uploadedUrl.isEmpty) {
            // Сеть недоступна или сбой загрузки — оставляем файл в очереди.
            continue;
          }

          // Повторно проверяем перед записью URL в Firestore.
          final latestAfterUpload = await _loadEntries();
          final stillMatches = latestAfterUpload.any(
            (e) =>
                e.familyId == entry.familyId &&
                e.itemId == entry.itemId &&
                e.filePath == entry.filePath,
          );
          if (!stillMatches) {
            await _storageService.deleteItemThumbnailByUrl(
              uploadedUrl,
              expectedFamilyId: entry.familyId,
            );
            continue;
          }

          try {
            await _updateItemImageInFirestore(
              familyId: entry.familyId,
              itemId: entry.itemId,
              imageUrl: uploadedUrl,
            );
            await _deleteFileIfExists(entry.filePath);
            await _removeEntryIfSameFile(entry);
            uploadedCount++;
          } on FirebaseException catch (e) {
            await _storageService.deleteItemThumbnailByUrl(
              uploadedUrl,
              expectedFamilyId: entry.familyId,
            );
            if (e.code == 'not-found') {
              await _deleteFileIfExists(entry.filePath);
              await _removeEntryIfSameFile(entry);
            }
          } catch (_) {
            await _storageService.deleteItemThumbnailByUrl(
              uploadedUrl,
              expectedFamilyId: entry.familyId,
            );
          }
        }
      } while (_flushPending);
    } finally {
      _isFlushing = false;
      _flushPending = false;
    }

    return uploadedCount;
  }

  Future<void> _removeEntryIfSameFile(_PendingImageUploadEntry target) {
    return _runSerialized(() async {
      final entries = await _loadEntries();
      var changed = false;
      final remaining = <_PendingImageUploadEntry>[];
      for (final e in entries) {
        if (e.familyId == target.familyId &&
            e.itemId == target.itemId &&
            e.filePath == target.filePath) {
          changed = true;
        } else {
          remaining.add(e);
        }
      }
      if (changed) {
        await _saveEntries(remaining);
      }
    });
  }

  /// Полностью очищает очередь и временные файлы (например, при выходе из аккаунта).
  Future<void> clearAll() {
    return _runSerialized(() async {
      _flushPending = false;
      final entries = await _loadEntries();
      for (final entry in entries) {
        await _deleteFileIfExists(entry.filePath);
      }
      try {
        final prefs = await _getPrefs();
        await prefs.remove(prefsKey);
      } catch (_) {}
    });
  }

  /// Возвращает количество ожидающих загрузки записей (для диагностики и тестов).
  Future<int> pendingCount() async {
    final entries = await _loadEntries();
    return entries.length;
  }
}

class _PendingImageUploadEntry {
  const _PendingImageUploadEntry({
    required this.familyId,
    required this.itemId,
    required this.filePath,
    required this.createdAtMs,
  });

  final String familyId;
  final String itemId;
  final String filePath;
  final int createdAtMs;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'familyId': familyId,
        'itemId': itemId,
        'filePath': filePath,
        'createdAtMs': createdAtMs,
      };

  factory _PendingImageUploadEntry.fromMap(Map<String, dynamic> map) {
    return _PendingImageUploadEntry(
      familyId: (map['familyId'] as String? ?? '').trim(),
      itemId: (map['itemId'] as String? ?? '').trim(),
      filePath: (map['filePath'] as String? ?? '').trim(),
      createdAtMs: (map['createdAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}
