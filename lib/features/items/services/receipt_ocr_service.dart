import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show immutable;

import '../../../models/shopping_item.dart';

/// Invokes a callable Firebase Cloud Function by [name].
typedef ReceiptCloudCaller = Future<Map<String, dynamic>> Function(
  String name,
  Map<String, dynamic> data,
);

@immutable
class ReceiptLineItem {
  const ReceiptLineItem({
    required this.name,
    this.quantity = 1,
    this.unitPrice,
    this.totalPrice,
    this.note,
  });

  factory ReceiptLineItem.fromMap(Map<String, dynamic> map) {
    final qtyRaw = (map['quantity'] as num?)?.toInt() ?? 1;
    final unit = (map['unitPrice'] as num?)?.toDouble();
    final total = (map['totalPrice'] as num?)?.toDouble();
    return ReceiptLineItem(
      name: (map['name'] as String? ?? '').trim(),
      quantity: qtyRaw < 1 ? 1 : qtyRaw,
      unitPrice: unit,
      totalPrice: total,
      note: (map['note'] as String?)?.trim(),
    );
  }

  final String name;
  final int quantity;
  final double? unitPrice;
  final double? totalPrice;
  final String? note;

  double? get effectiveUnitPrice {
    if (unitPrice != null && unitPrice! > 0) return unitPrice;
    if (totalPrice != null && totalPrice! > 0 && quantity > 0) {
      return double.parse((totalPrice! / quantity).toStringAsFixed(2));
    }
    return null;
  }
}

@immutable
class ParsedReceiptResult {
  const ParsedReceiptResult({
    this.storeName,
    this.currency,
    this.total,
    this.items = const <ReceiptLineItem>[],
  });

  factory ParsedReceiptResult.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    final items = <ReceiptLineItem>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is Map) {
          final parsed =
              ReceiptLineItem.fromMap(Map<String, dynamic>.from(raw));
          if (parsed.name.isNotEmpty) {
            items.add(parsed);
          }
        }
      }
    }
    return ParsedReceiptResult(
      storeName: (map['storeName'] as String?)?.trim(),
      currency: (map['currency'] as String?)?.trim().toUpperCase(),
      total: (map['total'] as num?)?.toDouble(),
      items: items,
    );
  }

  final String? storeName;
  final String? currency;
  final double? total;
  final List<ReceiptLineItem> items;
}

@immutable
class ReceiptItemMatch {
  const ReceiptItemMatch({
    required this.receiptItem,
    this.matchedListItem,
  });

  final ReceiptLineItem receiptItem;
  final ShoppingItem? matchedListItem;

  bool get isMatched => matchedListItem != null;
}

String _normalizeReceiptTokenText(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s]+', unicode: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

Set<String> _meaningfulTokens(String normalized) {
  return normalized
      .split(' ')
      .where((t) => t.length >= 2)
      .toSet();
}

/// Matches recognized receipt line items against existing [listItems],
/// prioritizing unpurchased items before already-purchased ones.
List<ReceiptItemMatch> matchReceiptToShoppingList({
  required List<ReceiptLineItem> receiptItems,
  required List<ShoppingItem> listItems,
}) {
  final orderedCandidates = <ShoppingItem>[
    ...listItems.where((i) => !i.isDone),
    ...listItems.where((i) => i.isDone),
  ];
  final usedIds = <String>{};
  final matches = <ReceiptItemMatch>[];

  for (final receiptItem in receiptItems) {
    final receiptNorm = _normalizeReceiptTokenText(receiptItem.name);
    final receiptTokens = _meaningfulTokens(receiptNorm);

    ShoppingItem? bestItem;
    var bestScore = 0.0;

    if (receiptNorm.isNotEmpty) {
      for (final candidate in orderedCandidates) {
        if (usedIds.contains(candidate.id)) continue;
        final candNorm = _normalizeReceiptTokenText(candidate.name);
        if (candNorm.isEmpty) continue;

        double score = 0.0;
        if (candNorm == receiptNorm) {
          score = 1.0;
        } else if (candNorm.length >= 3 &&
            receiptNorm.length >= 3 &&
            (receiptNorm.contains(candNorm) || candNorm.contains(receiptNorm))) {
          score = 0.85;
        } else if (receiptTokens.isNotEmpty) {
          final candTokens = _meaningfulTokens(candNorm);
          if (candTokens.isNotEmpty) {
            final intersection = receiptTokens.intersection(candTokens).length;
            if (intersection > 0) {
              final union = receiptTokens.union(candTokens).length;
              score = intersection / union;
            }
          }
        }

        if (score >= 0.33 && score > bestScore) {
          bestScore = score;
          bestItem = candidate;
        }
      }
    }

    if (bestItem != null) {
      usedIds.add(bestItem.id);
    }
    matches.add(
      ReceiptItemMatch(
        receiptItem: receiptItem,
        matchedListItem: bestItem,
      ),
    );
  }

  return matches;
}

/// Service that submits a receipt image to `parseReceiptImage` Cloud Function
/// and returns structured line items.
class ReceiptOcrService {
  ReceiptOcrService({ReceiptCloudCaller? cloudCaller})
      : _cloudCaller = cloudCaller ?? _defaultCloudCaller;

  static const int maxImageBytes = 4 * 1024 * 1024;

  final ReceiptCloudCaller _cloudCaller;

  static Future<Map<String, dynamic>> _defaultCloudCaller(
    String name,
    Map<String, dynamic> data,
  ) async {
    if (Firebase.apps.isEmpty || FirebaseAuth.instance.currentUser == null) {
      throw StateError('Authenticated Firebase session required for Receipt OCR');
    }
    final callable = FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable(name);
    final result = await callable.call<dynamic>(data);
    final raw = result.data;
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return const <String, dynamic>{};
  }

  Future<ParsedReceiptResult> recognizeReceipt({
    required Uint8List imageBytes,
    String mimeType = 'image/jpeg',
    String locale = 'ru',
  }) async {
    if (imageBytes.isEmpty) {
      throw ArgumentError('Receipt image bytes must not be empty');
    }
    if (imageBytes.lengthInBytes > maxImageBytes) {
      throw ArgumentError('Receipt image exceeds 4 MB limit');
    }
    final encoded = base64Encode(imageBytes);
    final payload = await _cloudCaller('parseReceiptImage', <String, dynamic>{
      'imageBase64': encoded,
      'mimeType': mimeType,
      'locale': locale == 'ru' ? 'ru' : 'en',
    });
    return ParsedReceiptResult.fromMap(payload);
  }
}
