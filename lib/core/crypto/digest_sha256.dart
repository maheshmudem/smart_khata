import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// Pure-Dart SHA-256 digest generator for offline backup integrity checksums.
///
/// Requires zero external packages and zero platform channels.
abstract final class DigestSha256 {
  static final Uint32List _initialHash = _deriveInitialHash();
  static final Uint32List _roundConstants = _deriveRoundConstants();

  /// Computes the lowercase 64-character hexadecimal SHA-256 digest of [bytes].
  static String hex(List<int> bytes) {
    final digest = compute(bytes);
    final buffer = StringBuffer();
    for (final byte in digest) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  /// Computes the lowercase hex SHA-256 digest of a UTF-8 [text] string.
  static String hexOfUtf8(String text) => hex(utf8.encode(text));

  /// Computes the 32-byte raw SHA-256 digest of [input].
  static Uint8List compute(List<int> input) {
    final bitLength = input.length * 8;
    final rem = (input.length + 9) % 64;
    final padZeros = rem == 0 ? 0 : 64 - rem;
    final padded = Uint8List(input.length + 1 + padZeros + 8)
      ..setRange(0, input.length, input);
    padded[input.length] = 0x80;

    ByteData.sublistView(padded, padded.length - 8)
      ..setUint32(0, (bitLength ~/ 4294967296) & 0xffffffff)
      ..setUint32(4, bitLength & 0xffffffff);

    var h0 = _initialHash[0];
    var h1 = _initialHash[1];
    var h2 = _initialHash[2];
    var h3 = _initialHash[3];
    var h4 = _initialHash[4];
    var h5 = _initialHash[5];
    var h6 = _initialHash[6];
    var h7 = _initialHash[7];

    final w = Uint32List(64);
    final data = ByteData.sublistView(padded);

    for (var offset = 0; offset < padded.length; offset += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = data.getUint32(offset + i * 4);
      }
      for (var i = 16; i < 64; i++) {
        final s0 =
            _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
        final s1 =
            _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final t1 = (h + s1 + ch + _roundConstants[i] + w[i]) & 0xffffffff;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final t2 = (s0 + maj) & 0xffffffff;

        h = g;
        g = f;
        f = e;
        e = (d + t1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (t1 + t2) & 0xffffffff;
      }

      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    final out = Uint8List(32);
    ByteData.sublistView(out)
      ..setUint32(0, h0)
      ..setUint32(4, h1)
      ..setUint32(8, h2)
      ..setUint32(12, h3)
      ..setUint32(16, h4)
      ..setUint32(20, h5)
      ..setUint32(24, h6)
      ..setUint32(28, h7);
    return out;
  }

  static int _rotr(int x, int n) => ((x >>> n) | (x << (32 - n))) & 0xffffffff;

  static List<int> _firstPrimes(int count) {
    final primes = <int>[];
    var candidate = 2;
    while (primes.length < count) {
      var prime = true;
      for (final p in primes) {
        if (p * p > candidate) break;
        if (candidate % p == 0) {
          prime = false;
          break;
        }
      }
      if (prime) primes.add(candidate);
      candidate++;
    }
    return primes;
  }

  static Uint32List _deriveInitialHash() {
    final primes = _firstPrimes(8);
    final result = Uint32List(8);
    for (var i = 0; i < 8; i++) {
      final root = math.sqrt(primes[i]);
      final frac = root - root.floor();
      result[i] = (frac * 4294967296.0).floor() & 0xffffffff;
    }
    return result;
  }

  static Uint32List _deriveRoundConstants() {
    final primes = _firstPrimes(64);
    final result = Uint32List(64);
    for (var i = 0; i < 64; i++) {
      final root = math.pow(primes[i], 1.0 / 3.0).toDouble();
      final frac = root - root.floor();
      result[i] = (frac * 4294967296.0).floor() & 0xffffffff;
    }
    return result;
  }
}
