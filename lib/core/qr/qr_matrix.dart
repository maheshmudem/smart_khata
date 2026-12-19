import 'dart:convert';
import 'dart:typed_data';

/// Immutable square QR code module grid generated completely offline.
///
/// Implements ISO/IEC 18004 Byte-mode QR Codes (Versions 1–10, Error
/// Correction Level M) so NPCI UPI links up to 213 UTF-8 bytes scan reliably
/// in GPay, PhonePe, Paytm, and BHIM without external packages.
final class QrMatrix {
  QrMatrix._(this.version, this.size, this._modules);

  /// Encodes UTF-8 [payload] into a scannable Level-M QR matrix.
  ///
  /// Throws [ArgumentError] if [payload] exceeds Version 10-M capacity (213 B).
  factory QrMatrix.encode(String payload) {
    final bytes = Uint8List.fromList(utf8.encode(payload));
    final spec = _pickVersionSpec(bytes.length);
    final codewords = _buildInterleavedCodewords(bytes, spec);
    final template = _ModuleCanvas(spec.size);
    _placeFunctionPatterns(template, spec);
    _placeDataBits(template, codewords);

    Uint8List? best;
    var bestPenalty = 1 << 30;
    for (var maskId = 0; maskId < 8; maskId++) {
      final candidate = template.applyMask(maskId);
      _writeFormatInfo(candidate, spec.size, maskId);
      final score = _penaltyScore(candidate, spec.size);
      if (score < bestPenalty) {
        bestPenalty = score;
        best = candidate;
      }
    }
    return QrMatrix._(spec.version, spec.size, best!);
  }

  /// QR version (`1..10`).
  final int version;

  /// Module width and height (`21..57`).
  final int size;

  final Uint8List _modules;

  /// Returns `true` when the module at ([row], [col]) is dark.
  bool isDark(int row, int col) => _modules[row * size + col] == 1;
}

final class _VersionSpec {
  const _VersionSpec({
    required this.version,
    required this.totalDataBytes,
    required this.eccPerBlock,
    required this.group1Blocks,
    required this.group1DataBytes,
    required this.group2Blocks,
    required this.group2DataBytes,
    required this.alignmentCenters,
  });

  final int version;
  final int totalDataBytes;
  final int eccPerBlock;
  final int group1Blocks;
  final int group1DataBytes;
  final int group2Blocks;
  final int group2DataBytes;
  final List<int> alignmentCenters;

  int get size => version * 4 + 17;
  int get countBits => version < 10 ? 8 : 16;

  /// Max UTF-8 byte length that fits with 4-bit mode header + length prefix.
  int get maxBytePayload => totalDataBytes - (countBits == 8 ? 2 : 3);
}

const List<_VersionSpec> _levelMSpecs = [
  _VersionSpec(
    version: 1,
    totalDataBytes: 16,
    eccPerBlock: 10,
    group1Blocks: 1,
    group1DataBytes: 16,
    group2Blocks: 0,
    group2DataBytes: 0,
    alignmentCenters: [],
  ),
  _VersionSpec(
    version: 2,
    totalDataBytes: 28,
    eccPerBlock: 16,
    group1Blocks: 1,
    group1DataBytes: 28,
    group2Blocks: 0,
    group2DataBytes: 0,
    alignmentCenters: [6, 18],
  ),
  _VersionSpec(
    version: 3,
    totalDataBytes: 44,
    eccPerBlock: 26,
    group1Blocks: 1,
    group1DataBytes: 44,
    group2Blocks: 0,
    group2DataBytes: 0,
    alignmentCenters: [6, 22],
  ),
  _VersionSpec(
    version: 4,
    totalDataBytes: 64,
    eccPerBlock: 18,
    group1Blocks: 2,
    group1DataBytes: 32,
    group2Blocks: 0,
    group2DataBytes: 0,
    alignmentCenters: [6, 26],
  ),
  _VersionSpec(
    version: 5,
    totalDataBytes: 86,
    eccPerBlock: 24,
    group1Blocks: 2,
    group1DataBytes: 43,
    group2Blocks: 0,
    group2DataBytes: 0,
    alignmentCenters: [6, 30],
  ),
  _VersionSpec(
    version: 6,
    totalDataBytes: 108,
    eccPerBlock: 16,
    group1Blocks: 4,
    group1DataBytes: 27,
    group2Blocks: 0,
    group2DataBytes: 0,
    alignmentCenters: [6, 34],
  ),
  _VersionSpec(
    version: 7,
    totalDataBytes: 124,
    eccPerBlock: 18,
    group1Blocks: 4,
    group1DataBytes: 31,
    group2Blocks: 0,
    group2DataBytes: 0,
    alignmentCenters: [6, 22, 38],
  ),
  _VersionSpec(
    version: 8,
    totalDataBytes: 154,
    eccPerBlock: 22,
    group1Blocks: 2,
    group1DataBytes: 38,
    group2Blocks: 2,
    group2DataBytes: 39,
    alignmentCenters: [6, 24, 42],
  ),
  _VersionSpec(
    version: 9,
    totalDataBytes: 182,
    eccPerBlock: 22,
    group1Blocks: 3,
    group1DataBytes: 36,
    group2Blocks: 2,
    group2DataBytes: 37,
    alignmentCenters: [6, 26, 46],
  ),
  _VersionSpec(
    version: 10,
    totalDataBytes: 216,
    eccPerBlock: 26,
    group1Blocks: 4,
    group1DataBytes: 43,
    group2Blocks: 1,
    group2DataBytes: 44,
    alignmentCenters: [6, 28, 50],
  ),
];

_VersionSpec _pickVersionSpec(int byteLength) {
  for (final spec in _levelMSpecs) {
    if (byteLength <= spec.maxBytePayload) return spec;
  }
  throw ArgumentError.value(
    byteLength,
    'payload',
    'QR payload exceeds 213 UTF-8 bytes.',
  );
}

Uint8List _buildInterleavedCodewords(Uint8List payload, _VersionSpec spec) {
  final bits = _BitStream()
    ..append(0x4, 4)
    ..append(payload.length, spec.countBits);
  for (final byte in payload) {
    bits.append(byte, 8);
  }
  final targetBits = spec.totalDataBytes * 8;
  final termBits = (targetBits - bits.length).clamp(0, 4);
  bits.append(0, termBits);
  final padAlign = (8 - (bits.length % 8)) % 8;
  bits.append(0, padAlign);

  var padToggle = true;
  while (bits.length < targetBits) {
    bits.append(padToggle ? 0xEC : 0x11, 8);
    padToggle = !padToggle;
  }
  final rawData = bits.toBytes();

  final dataBlocks = <Uint8List>[];
  final eccBlocks = <Uint8List>[];
  final generator = _Galois256.generatorPolynomial(spec.eccPerBlock);
  var cursor = 0;

  void sliceGroup(int blockCount, int dataLen) {
    for (var b = 0; b < blockCount; b++) {
      final slice = Uint8List.sublistView(rawData, cursor, cursor + dataLen);
      cursor += dataLen;
      dataBlocks.add(slice);
      eccBlocks.add(_Galois256.remainder(slice, generator));
    }
  }

  sliceGroup(spec.group1Blocks, spec.group1DataBytes);
  sliceGroup(spec.group2Blocks, spec.group2DataBytes);

  final totalBlocks = spec.group1Blocks + spec.group2Blocks;
  final totalOut = spec.totalDataBytes + totalBlocks * spec.eccPerBlock;
  final out = Uint8List(totalOut);
  var outIdx = 0;

  final maxDataLen = spec.group2DataBytes > spec.group1DataBytes
      ? spec.group2DataBytes
      : spec.group1DataBytes;
  for (var i = 0; i < maxDataLen; i++) {
    for (final block in dataBlocks) {
      if (i < block.length) out[outIdx++] = block[i];
    }
  }
  for (var i = 0; i < spec.eccPerBlock; i++) {
    for (final block in eccBlocks) {
      out[outIdx++] = block[i];
    }
  }
  return out;
}

final class _BitStream {
  final List<int> _bytes = <int>[];
  int _bitCount = 0;

  int get length => _bitCount;

  void append(int value, int width) {
    for (var shift = width - 1; shift >= 0; shift--) {
      final bit = (value >> shift) & 1;
      final byteIdx = _bitCount >> 3;
      if (byteIdx == _bytes.length) _bytes.add(0);
      if (bit == 1) _bytes[byteIdx] |= 1 << (7 - (_bitCount & 7));
      _bitCount++;
    }
  }

  Uint8List toBytes() => Uint8List.fromList(_bytes);
}

abstract final class _Galois256 {
  static int multiply(int a, int b) {
    var x = a;
    var y = b;
    var acc = 0;
    for (var i = 0; i < 8; i++) {
      if ((y & 1) != 0) acc ^= x;
      final carry = (x & 0x80) != 0;
      x = (x << 1) & 0xff;
      if (carry) x ^= 0x1d;
      y >>= 1;
    }
    return acc;
  }

  /// Returns monic generator coefficients excluding the leading `1`.
  static Uint8List generatorPolynomial(int degree) {
    var poly = Uint8List(degree);
    poly[degree - 1] = 1;
    var root = 1;
    for (var i = 0; i < degree; i++) {
      final next = Uint8List(degree);
      for (var j = 0; j < degree; j++) {
        next[j] = multiply(poly[j], root);
        if (j + 1 < degree) next[j] ^= poly[j + 1];
      }
      poly = next;
      root = multiply(root, 2);
    }
    return poly;
  }

  static Uint8List remainder(Uint8List data, Uint8List generator) {
    final eccLen = generator.length;
    final rem = Uint8List(eccLen);
    for (final byte in data) {
      final lead = byte ^ rem[0];
      for (var i = 0; i < eccLen - 1; i++) {
        rem[i] = rem[i + 1] ^ multiply(generator[i], lead);
      }
      rem[eccLen - 1] = multiply(generator[eccLen - 1], lead);
    }
    return rem;
  }
}

final class _ModuleCanvas {
  _ModuleCanvas(this.size)
    : modules = Uint8List(size * size),
      isFunction = Uint8List(size * size);

  final int size;
  final Uint8List modules;
  final Uint8List isFunction;

  void setFunction(int row, int col, {required bool dark}) {
    if (row < 0 || col < 0 || row >= size || col >= size) return;
    final idx = row * size + col;
    modules[idx] = dark ? 1 : 0;
    isFunction[idx] = 1;
  }

  void setData(int row, int col, {required bool dark}) {
    modules[row * size + col] = dark ? 1 : 0;
  }

  Uint8List applyMask(int maskId) {
    final out = Uint8List.fromList(modules);
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final idx = r * size + c;
        if (isFunction[idx] == 1) continue;
        final invert = switch (maskId) {
          0 => (r + c).isEven,
          1 => r.isEven,
          2 => c % 3 == 0,
          3 => (r + c) % 3 == 0,
          4 => ((r ~/ 2) + (c ~/ 3)).isEven,
          5 => ((r * c) % 2) + ((r * c) % 3) == 0,
          6 => (((r * c) % 2) + ((r * c) % 3)).isEven,
          7 => (((r + c) % 2) + ((r * c) % 3)).isEven,
          _ => false,
        };
        if (invert) out[idx] ^= 1;
      }
    }
    return out;
  }
}

void _placeFunctionPatterns(_ModuleCanvas canvas, _VersionSpec spec) {
  final n = spec.size;

  // Timing strips.
  for (var i = 0; i < n; i++) {
    canvas
      ..setFunction(6, i, dark: i.isEven)
      ..setFunction(i, 6, dark: i.isEven);
  }

  // Three finder patterns with 1-module white separators.
  void drawFinder(int top, int left) {
    for (var dr = -1; dr <= 7; dr++) {
      for (var dc = -1; dc <= 7; dc++) {
        final r = top + dr;
        final c = left + dc;
        if (r < 0 || c < 0 || r >= n || c >= n) continue;
        final inOuter = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
        final border = dr == 0 || dr == 6 || dc == 0 || dc == 6;
        final core = dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4;
        canvas.setFunction(r, c, dark: inOuter && (border || core));
      }
    }
  }

  drawFinder(0, 0);
  drawFinder(0, n - 7);
  drawFinder(n - 7, 0);

  // Alignment patterns (skipping centers that overlap any finder).
  final centers = spec.alignmentCenters;
  for (var i = 0; i < centers.length; i++) {
    for (var j = 0; j < centers.length; j++) {
      final isTopLeft = i == 0 && j == 0;
      final isTopRight = i == 0 && j == centers.length - 1;
      final isBottomLeft = i == centers.length - 1 && j == 0;
      if (isTopLeft || isTopRight || isBottomLeft) continue;
      final cr = centers[i];
      final cc = centers[j];
      for (var dr = -2; dr <= 2; dr++) {
        for (var dc = -2; dc <= 2; dc++) {
          final ring = dr.abs() == 2 || dc.abs() == 2;
          final dot = dr == 0 && dc == 0;
          canvas.setFunction(cr + dr, cc + dc, dark: ring || dot);
        }
      }
    }
  }

  // Reserve format information cells + fixed dark module.
  for (var i = 0; i <= 8; i++) {
    if (i != 6) {
      canvas
        ..setFunction(8, i, dark: false)
        ..setFunction(i, 8, dark: false);
    }
  }
  for (var i = 0; i < 8; i++) {
    canvas.setFunction(8, n - 1 - i, dark: false);
  }
  for (var i = 0; i < 7; i++) {
    canvas.setFunction(n - 1 - i, 8, dark: false);
  }
  canvas.setFunction(n - 8, 8, dark: true);

  // Version information strips (Versions 7–10).
  if (spec.version >= 7) {
    final bits = _versionBchBits(spec.version);
    for (var i = 0; i < 18; i++) {
      final dark = ((bits >> i) & 1) == 1;
      final major = i ~/ 3;
      final minor = i % 3;
      canvas
        ..setFunction(major, n - 11 + minor, dark: dark)
        ..setFunction(n - 11 + minor, major, dark: dark);
    }
  }
}

void _placeDataBits(_ModuleCanvas canvas, Uint8List codewords) {
  final n = canvas.size;
  var bitIndex = 0;
  final totalBits = codewords.length * 8;
  var upward = true;

  for (var rightCol = n - 1; rightCol >= 1; rightCol -= 2) {
    if (rightCol == 6) rightCol = 5;
    for (var step = 0; step < n; step++) {
      final row = upward ? (n - 1 - step) : step;
      for (var offset = 0; offset < 2; offset++) {
        final col = rightCol - offset;
        if (canvas.isFunction[row * n + col] == 1) continue;
        var dark = false;
        if (bitIndex < totalBits) {
          dark = ((codewords[bitIndex >> 3] >> (7 - (bitIndex & 7))) & 1) == 1;
          bitIndex++;
        }
        canvas.setData(row, col, dark: dark);
      }
    }
    upward = !upward;
  }
}

int _formatBchBits(int maskId) {
  // ECC Level M indicator is `00` (0), followed by 3-bit mask ID.
  final data = maskId & 0x7;
  var rem = data;
  for (var i = 0; i < 10; i++) {
    rem = (rem << 1) ^ (((rem >> 9) & 1) * 0x537);
  }
  return ((data << 10) | rem) ^ 0x5412;
}

int _versionBchBits(int version) {
  var rem = version;
  for (var i = 0; i < 12; i++) {
    rem = (rem << 1) ^ (((rem >> 11) & 1) * 0x1F25);
  }
  return (version << 12) | rem;
}

void _writeFormatInfo(Uint8List grid, int n, int maskId) {
  final bits = _formatBchBits(maskId);
  int bitAt(int i) => (bits >> i) & 1;

  // Copy 1: around top-left finder.
  for (var i = 0; i <= 5; i++) {
    grid[i * n + 8] = bitAt(i);
  }
  grid[7 * n + 8] = bitAt(6);
  grid[8 * n + 8] = bitAt(7);
  grid[8 * n + 7] = bitAt(8);
  for (var i = 9; i < 15; i++) {
    grid[8 * n + (14 - i)] = bitAt(i);
  }

  // Copy 2: top-right horizontal & bottom-left vertical.
  for (var i = 0; i < 8; i++) {
    grid[8 * n + (n - 1 - i)] = bitAt(i);
  }
  for (var i = 8; i < 15; i++) {
    grid[(n - 15 + i) * n + 8] = bitAt(i);
  }
  grid[(n - 8) * n + 8] = 1;
}

int _penaltyScore(Uint8List grid, int n) {
  var score = 0;

  // Rule 1 & Rule 3 along rows and columns.
  for (var pass = 0; pass < 2; pass++) {
    for (var i = 0; i < n; i++) {
      var runColor = -1;
      var runLen = 0;
      var history = 0;
      for (var j = 0; j < n; j++) {
        final v = pass == 0 ? grid[i * n + j] : grid[j * n + i];
        if (v == runColor) {
          runLen++;
          if (runLen == 5) {
            score += 3;
          } else if (runLen > 5) {
            score += 1;
          }
        } else {
          runColor = v;
          runLen = 1;
        }
        history = ((history << 1) | v) & 0x7FF;
        if (j >= 10 && (history == 0x5D0 || history == 0x05D)) {
          score += 40;
        }
      }
    }
  }

  // Rule 2: 2×2 uniform blocks.
  for (var r = 0; r < n - 1; r++) {
    for (var c = 0; c < n - 1; c++) {
      final v = grid[r * n + c];
      if (v == grid[r * n + c + 1] &&
          v == grid[(r + 1) * n + c] &&
          v == grid[(r + 1) * n + c + 1]) {
        score += 3;
      }
    }
  }

  // Rule 4: dark/light proportion balance.
  var darkCount = 0;
  for (final v in grid) {
    darkCount += v;
  }
  final total = n * n;
  final k = ((darkCount * 20 - total * 10).abs() + total - 1) ~/ total - 1;
  if (k > 0) score += k * 10;

  return score;
}
