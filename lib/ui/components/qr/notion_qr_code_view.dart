import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';

/// Чистый Dart-генератор QR-кодов стандарта ISO/IEC 18004 (Byte mode, ECC Level L,
/// версии 1–4 для строк до 78 байт) в минималистичной рамке Notion.
class NotionQrCodeView extends StatelessWidget {
  final String data;
  final double size;

  const NotionQrCodeView({
    super.key,
    required this.data,
    this.size = 168,
  });

  @visibleForTesting
  static List<List<bool>> debugEncodeMatrix(String data) =>
      _QrEncoder.encode(data);

  @visibleForTesting
  static void debugClearCache() => _QrEncoder.clearCache();

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final matrix = _QrEncoder.encode(data);

    return Semantics(
      image: true,
      label: Localizations.of<AppLocalizations>(
            context,
            AppLocalizations,
          )?.inviteQrCodeSemantics ??
          'QR code',
      child: Container(
        width: size + 24,
        height: size + 24,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          // QR-код всегда на белой подложке с чёрными модулями для надёжного сканирования камерой.
          color: Colors.white,
          borderRadius: AppRadius.buttonBorder,
          border: Border.all(color: colors.outlineVariant, width: 1.0),
        ),
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.square(size),
            painter: _QrCodePainter(
              matrix: matrix,
              foregroundColor: Colors.black,
            ),
          ),
        ),
      ),
    );
  }
}

class _QrCodePainter extends CustomPainter {
  final List<List<bool>> matrix;
  final Color foregroundColor;

  const _QrCodePainter({
    required this.matrix,
    required this.foregroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final moduleCount = matrix.length;
    if (moduleCount == 0) return;

    const quietZone = 2;
    final totalModules = moduleCount + quietZone * 2;
    final moduleSize = math.min(size.width, size.height) / totalModules;
    final originX = (size.width - moduleSize * totalModules) / 2;
    final originY = (size.height - moduleSize * totalModules) / 2;

    final paint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var r = 0; r < moduleCount; r++) {
      for (var c = 0; c < moduleCount; c++) {
        if (!matrix[r][c]) continue;
        final rect = Rect.fromLTWH(
          originX + (c + quietZone) * moduleSize,
          originY + (r + quietZone) * moduleSize,
          moduleSize + 0.05,
          moduleSize + 0.05,
        );
        canvas.drawRect(rect, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrCodePainter oldDelegate) {
    return oldDelegate.matrix != matrix ||
        oldDelegate.foregroundColor != foregroundColor;
  }
}

class _QrVersionSpec {
  final int version;
  final int dataCodewords;
  final int ecCodewords;
  final List<int> alignmentCenters;

  const _QrVersionSpec({
    required this.version,
    required this.dataCodewords,
    required this.ecCodewords,
    required this.alignmentCenters,
  });

  int get size => 17 + 4 * version;
}

class _QrEncoder {
  static const List<_QrVersionSpec> _versions = [
    _QrVersionSpec(
      version: 1,
      dataCodewords: 19,
      ecCodewords: 7,
      alignmentCenters: [],
    ),
    _QrVersionSpec(
      version: 2,
      dataCodewords: 34,
      ecCodewords: 10,
      alignmentCenters: [6, 18],
    ),
    _QrVersionSpec(
      version: 3,
      dataCodewords: 55,
      ecCodewords: 15,
      alignmentCenters: [6, 22],
    ),
    _QrVersionSpec(
      version: 4,
      dataCodewords: 80,
      ecCodewords: 20,
      alignmentCenters: [6, 26],
    ),
  ];

  static final List<int> _exp = List<int>.filled(512, 0);
  static final List<int> _log = List<int>.filled(256, 0);
  static bool _gfReady = false;

  static void _ensureGfTables() {
    if (_gfReady) return;
    var x = 1;
    for (var i = 0; i < 255; i++) {
      _exp[i] = x;
      _log[x] = i;
      x <<= 1;
      if ((x & 0x100) != 0) {
        x ^= 0x11D;
      }
    }
    for (var i = 255; i < 512; i++) {
      _exp[i] = _exp[i - 255];
    }
    _gfReady = true;
  }

  static int _gfMul(int a, int b) {
    if (a == 0 || b == 0) return 0;
    return _exp[_log[a] + _log[b]];
  }

  static List<int> _generatorPolynomial(int degree) {
    _ensureGfTables();
    var poly = <int>[1];
    for (var i = 0; i < degree; i++) {
      final factor = <int>[1, _exp[i]];
      final next = List<int>.filled(poly.length + 1, 0);
      for (var p = 0; p < poly.length; p++) {
        for (var f = 0; f < factor.length; f++) {
          next[p + f] ^= _gfMul(poly[p], factor[f]);
        }
      }
      poly = next;
    }
    return poly;
  }

  static List<int> _computeEcBytes(List<int> data, int ecCount) {
    final gen = _generatorPolynomial(ecCount);
    final padded = <int>[...data, ...List<int>.filled(ecCount, 0)];
    for (var i = 0; i < data.length; i++) {
      final coef = padded[i];
      if (coef == 0) continue;
      for (var j = 0; j < gen.length; j++) {
        padded[i + j] ^= _gfMul(gen[j], coef);
      }
    }
    return padded.sublist(data.length);
  }

  static const int _maxCacheEntries = 16;
  static final Map<String, List<List<bool>>> _matrixCache =
      <String, List<List<bool>>>{};

  static void clearCache() => _matrixCache.clear();

  static List<List<bool>> encode(String input) {
    final cached = _matrixCache.remove(input);
    if (cached != null) {
      _matrixCache[input] = cached;
      return cached;
    }

    final matrix = _encodeUncached(input);
    if (_matrixCache.length >= _maxCacheEntries) {
      _matrixCache.remove(_matrixCache.keys.first);
    }
    _matrixCache[input] = matrix;
    return matrix;
  }

  static List<List<bool>> _encodeUncached(String input) {
    final bytes = utf8.encode(input);
    final spec = _versions.firstWhere(
      (v) => 12 + bytes.length * 8 <= v.dataCodewords * 8,
      orElse: () => _versions.last,
    );
    final maxBytes = spec.dataCodewords - 2;
    final payload = bytes.length > maxBytes ? bytes.sublist(0, maxBytes) : bytes;

    final bits = <int>[];
    void pushBits(int value, int bitCount) {
      for (var i = bitCount - 1; i >= 0; i--) {
        bits.add((value >> i) & 1);
      }
    }

    // Mode indicator: Byte (0100), character count indicator: 8 bits for V1-V9.
    pushBits(0x4, 4);
    pushBits(payload.length, 8);
    for (final b in payload) {
      pushBits(b, 8);
    }

    final maxDataBits = spec.dataCodewords * 8;
    final terminatorLen = math.min(4, maxDataBits - bits.length);
    for (var i = 0; i < terminatorLen; i++) {
      bits.add(0);
    }
    while (bits.length % 8 != 0) {
      bits.add(0);
    }

    final dataCodewords = <int>[];
    for (var i = 0; i < bits.length; i += 8) {
      var byte = 0;
      for (var b = 0; b < 8; b++) {
        byte = (byte << 1) | bits[i + b];
      }
      dataCodewords.add(byte);
    }

    var padToggle = true;
    while (dataCodewords.length < spec.dataCodewords) {
      dataCodewords.add(padToggle ? 0xEC : 0x11);
      padToggle = !padToggle;
    }

    final ecCodewords = _computeEcBytes(dataCodewords, spec.ecCodewords);
    final allCodewords = <int>[...dataCodewords, ...ecCodewords];
    final allBits = <bool>[];
    for (final cw in allCodewords) {
      for (var i = 7; i >= 0; i--) {
        allBits.add(((cw >> i) & 1) == 1);
      }
    }

    final size = spec.size;
    final isFunction = List.generate(size, (_) => List<bool>.filled(size, false));
    final base = List.generate(size, (_) => List<bool>.filled(size, false));

    void setFunc(int r, int c, bool dark) {
      if (r < 0 || r >= size || c < 0 || c >= size) return;
      isFunction[r][c] = true;
      base[r][c] = dark;
    }

    void drawFinder(int top, int left) {
      for (var dr = -1; dr <= 7; dr++) {
        for (var dc = -1; dc <= 7; dc++) {
          final r = top + dr;
          final c = left + dc;
          if (r < 0 || r >= size || c < 0 || c >= size) continue;
          final inBox = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
          final dark = inBox &&
              (dr == 0 ||
                  dr == 6 ||
                  dc == 0 ||
                  dc == 6 ||
                  (dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4));
          setFunc(r, c, dark);
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, size - 7);
    drawFinder(size - 7, 0);

    // Alignment patterns (skip corners overlapping finder patterns).
    for (final cr in spec.alignmentCenters) {
      for (final cc in spec.alignmentCenters) {
        final overlapsTopLeft = cr <= 8 && cc <= 8;
        final overlapsTopRight = cr <= 8 && cc >= size - 9;
        final overlapsBottomLeft = cr >= size - 9 && cc <= 8;
        if (overlapsTopLeft || overlapsTopRight || overlapsBottomLeft) {
          continue;
        }
        for (var dr = -2; dr <= 2; dr++) {
          for (var dc = -2; dc <= 2; dc++) {
            final dark = dr.abs() == 2 || dc.abs() == 2 || (dr == 0 && dc == 0);
            setFunc(cr + dr, cc + dc, dark);
          }
        }
      }
    }

    // Timing patterns.
    for (var i = 8; i < size - 8; i++) {
      final dark = i.isEven;
      setFunc(6, i, dark);
      setFunc(i, 6, dark);
    }

    // Dark module.
    setFunc(4 * spec.version + 9, 8, true);

    // Reserve format information cells so zig-zag placement skips them.
    for (var i = 0; i <= 8; i++) {
      if (i != 6) {
        isFunction[8][i] = true;
        isFunction[i][8] = true;
      }
    }
    for (var i = size - 8; i < size; i++) {
      isFunction[8][i] = true;
    }
    for (var i = size - 7; i < size; i++) {
      isFunction[i][8] = true;
    }

    // Place data + EC bits in standard zig-zag order.
    var bitIdx = 0;
    var goingUp = true;
    for (var right = size - 1; right >= 1; right -= 2) {
      if (right == 6) right = 5;
      for (var step = 0; step < size; step++) {
        final r = goingUp ? (size - 1 - step) : step;
        for (var offset = 0; offset < 2; offset++) {
          final c = right - offset;
          if (!isFunction[r][c]) {
            final bit = bitIdx < allBits.length ? allBits[bitIdx] : false;
            base[r][c] = bit;
            bitIdx++;
          }
        }
      }
      goingUp = !goingUp;
    }

    // Evaluate all 8 mask patterns and pick the lowest penalty.
    List<List<bool>>? bestMatrix;
    var bestPenalty = 1 << 30;

    for (var mask = 0; mask < 8; mask++) {
      final candidate = List.generate(size, (r) {
        return List.generate(size, (c) {
          if (isFunction[r][c]) return base[r][c];
          final invert = _maskCondition(mask, r, c);
          return invert ? !base[r][c] : base[r][c];
        });
      });
      _applyFormatBits(candidate, mask);
      final penalty = _calculatePenalty(candidate);
      if (penalty < bestPenalty) {
        bestPenalty = penalty;
        bestMatrix = candidate;
      }
    }

    return bestMatrix!;
  }

  static bool _maskCondition(int mask, int r, int c) {
    return switch (mask) {
      0 => (r + c) % 2 == 0,
      1 => r % 2 == 0,
      2 => c % 3 == 0,
      3 => (r + c) % 3 == 0,
      4 => ((r ~/ 2) + (c ~/ 3)) % 2 == 0,
      5 => ((r * c) % 2) + ((r * c) % 3) == 0,
      6 => (((r * c) % 2) + ((r * c) % 3)) % 2 == 0,
      7 => (((r + c) % 2) + ((r * c) % 3)) % 2 == 0,
      _ => false,
    };
  }

  static void _applyFormatBits(List<List<bool>> matrix, int mask) {
    final size = matrix.length;
    // ECC Level L = 01 (binary) -> 5-bit data: (01 << 3) | mask.
    final data = (0x01 << 3) | (mask & 0x07);
    var rem = data << 10;
    for (var bit = 14; bit >= 10; bit--) {
      if ((rem & (1 << bit)) != 0) {
        rem ^= 0x537 << (bit - 10);
      }
    }
    final formatBits = ((data << 10) | rem) ^ 0x5412;

    bool bitAt(int i) => ((formatBits >> i) & 1) == 1;

    // Copy 1: around top-left finder pattern.
    matrix[8][0] = bitAt(14);
    matrix[8][1] = bitAt(13);
    matrix[8][2] = bitAt(12);
    matrix[8][3] = bitAt(11);
    matrix[8][4] = bitAt(10);
    matrix[8][5] = bitAt(9);
    matrix[8][7] = bitAt(8);
    matrix[8][8] = bitAt(7);
    matrix[7][8] = bitAt(6);
    matrix[5][8] = bitAt(5);
    matrix[4][8] = bitAt(4);
    matrix[3][8] = bitAt(3);
    matrix[2][8] = bitAt(2);
    matrix[1][8] = bitAt(1);
    matrix[0][8] = bitAt(0);

    // Copy 2: bottom-left and top-right.
    for (var i = 0; i <= 6; i++) {
      matrix[size - 1 - i][8] = bitAt(14 - i);
    }
    for (var i = 0; i <= 7; i++) {
      matrix[8][size - 8 + i] = bitAt(7 - i);
    }
  }

  static int _calculatePenalty(List<List<bool>> m) {
    final n = m.length;
    var penalty = 0;

    // 1. Adjacent same-color runs (rows & columns).
    for (var i = 0; i < n; i++) {
      var rowRun = 1;
      var colRun = 1;
      for (var j = 1; j < n; j++) {
        if (m[i][j] == m[i][j - 1]) {
          rowRun++;
        } else {
          if (rowRun >= 5) penalty += 3 + (rowRun - 5);
          rowRun = 1;
        }
        if (m[j][i] == m[j - 1][i]) {
          colRun++;
        } else {
          if (colRun >= 5) penalty += 3 + (colRun - 5);
          colRun = 1;
        }
      }
      if (rowRun >= 5) penalty += 3 + (rowRun - 5);
      if (colRun >= 5) penalty += 3 + (colRun - 5);
    }

    // 2. 2x2 blocks of same color.
    for (var r = 0; r < n - 1; r++) {
      for (var c = 0; c < n - 1; c++) {
        final v = m[r][c];
        if (v == m[r][c + 1] && v == m[r + 1][c] && v == m[r + 1][c + 1]) {
          penalty += 3;
        }
      }
    }

    // 3. Dark ratio.
    var darkCount = 0;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (m[r][c]) darkCount++;
      }
    }
    final percent = (darkCount * 100) ~/ (n * n);
    final diff = ((percent - 50).abs()) ~/ 5;
    penalty += diff * 10;

    return penalty;
  }
}
