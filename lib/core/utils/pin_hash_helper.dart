import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Utilitas hashing PIN 6 digit dengan random salt & stretched SHA-256 murni Dart
/// (tanpa dependensi eksternal) serta perbandingan constant-time.
class PinHashHelper {
  PinHashHelper._();

  static const String _prefix = 'v1';
  static const int _iterations = 4096;
  static final RegExp _pinRegex = RegExp(r'^\d{6}$');

  static bool isValidPinFormat(String pin) => _pinRegex.hasMatch(pin);

  static bool isHashed(String stored) => stored.startsWith('$_prefix:');

  static String hashPin(String pin) {
    final Random rng = Random.secure();
    final List<int> saltBytes =
        List<int>.generate(16, (_) => rng.nextInt(256));
    final String saltHex = _bytesToHex(saltBytes);
    final String digestHex = _stretch(pin, saltBytes);
    return '$_prefix:$saltHex:$digestHex';
  }

  static bool verifyPin(String pin, String stored) {
    if (!isHashed(stored)) {
      return _constantTimeEquals(pin, stored);
    }
    final List<String> parts = stored.split(':');
    if (parts.length != 3 || parts[0] != _prefix) {
      return false;
    }
    final List<int>? saltBytes = _hexToBytes(parts[1]);
    if (saltBytes == null) {
      return false;
    }
    final String expected = _stretch(pin, saltBytes);
    return _constantTimeEquals(expected, parts[2]);
  }

  static String _stretch(String pin, List<int> saltBytes) {
    final List<int> pinBytes = utf8.encode(pin);
    List<int> acc = _sha256(<int>[...saltBytes, ...pinBytes]);
    for (int i = 1; i < _iterations; i++) {
      acc = _sha256(<int>[...acc, ...saltBytes, ...pinBytes]);
    }
    return _bytesToHex(acc);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) {
      return false;
    }
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String _bytesToHex(List<int> bytes) {
    final StringBuffer sb = StringBuffer();
    for (final int b in bytes) {
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }

  static List<int>? _hexToBytes(String hex) {
    if (hex.length.isOdd) {
      return null;
    }
    final List<int> out = <int>[];
    for (int i = 0; i < hex.length; i += 2) {
      final int? val = int.tryParse(hex.substring(i, i + 2), radix: 16);
      if (val == null) {
        return null;
      }
      out.add(val);
    }
    return out;
  }

  static const List<int> _k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  static int _rotr(int x, int n) => ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

  static List<int> _sha256(List<int> input) {
    final int bitLen = input.length * 8;
    final int padLen = ((56 - (input.length + 1) % 64) + 64) % 64;
    final Uint8List padded = Uint8List(input.length + 1 + padLen + 8);
    padded.setRange(0, input.length, input);
    padded[input.length] = 0x80;
    final ByteData lenView = ByteData.sublistView(padded, padded.length - 8);
    lenView.setUint32(0, (bitLen >> 32) & 0xffffffff, Endian.big);
    lenView.setUint32(4, bitLen & 0xffffffff, Endian.big);

    int h0 = 0x6a09e667;
    int h1 = 0xbb67ae85;
    int h2 = 0x3c6ef372;
    int h3 = 0xa54ff53a;
    int h4 = 0x510e527f;
    int h5 = 0x9b05688c;
    int h6 = 0x1f83d9ab;
    int h7 = 0x5be0cd19;

    final Uint32List w = Uint32List(64);
    final ByteData data = ByteData.sublistView(padded);
    for (int chunk = 0; chunk < padded.length; chunk += 64) {
      for (int i = 0; i < 16; i++) {
        w[i] = data.getUint32(chunk + i * 4, Endian.big);
      }
      for (int i = 16; i < 64; i++) {
        final int s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
        final int s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      int a = h0, b = h1, c = h2, d = h3, e = h4, f = h5, g = h6, h = h7;
      for (int i = 0; i < 64; i++) {
        final int s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final int ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final int temp1 = (h + s1 + ch + _k[i] + w[i]) & 0xffffffff;
        final int s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final int maj = (a & b) ^ (a & c) ^ (b & c);
        final int temp2 = (s0 + maj) & 0xffffffff;
        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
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

    final ByteData out = ByteData(32);
    out.setUint32(0, h0, Endian.big);
    out.setUint32(4, h1, Endian.big);
    out.setUint32(8, h2, Endian.big);
    out.setUint32(12, h3, Endian.big);
    out.setUint32(16, h4, Endian.big);
    out.setUint32(20, h5, Endian.big);
    out.setUint32(24, h6, Endian.big);
    out.setUint32(28, h7, Endian.big);
    return out.buffer.asUint8List();
  }
}
