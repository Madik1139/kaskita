import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';

/// Utilitas hashing PIN 6 digit menggunakan PBKDF2-HMAC-SHA256 (`v2`) dengan
/// random salt 128-bit, eksekusi isolate (`compute`), serta perbandingan constant-time.
/// Tetap mendukung verifikasi hash `v1` dan plaintext lama untuk upgrade otomatis.
class PinHashHelper {
  PinHashHelper._();

  static const String _v1Prefix = 'v1';
  static const String _v2Prefix = 'v2';
  static const int _v1Iterations = 4096;
  static const int defaultPbkdf2Iterations = 100000;
  static final RegExp _pinRegex = RegExp(r'^\d{6}$');

  static bool isValidPinFormat(String pin) => _pinRegex.hasMatch(pin);

  static bool isHashed(String stored) =>
      stored.startsWith('$_v2Prefix:') || stored.startsWith('$_v1Prefix:');

  static bool isLatestHash(String stored) => stored.startsWith('$_v2Prefix:');

  /// Hashing sinkron PBKDF2-HMAC-SHA256 (`v2:<iter>:<saltHex>:<dkHex>`).
  static String hashPin(
    String pin, {
    int iterations = defaultPbkdf2Iterations,
  }) {
    final Random rng = Random.secure();
    final Uint8List saltBytes = Uint8List.fromList(
      List<int>.generate(16, (_) => rng.nextInt(256)),
    );
    return _hashPinWithSalt((pin: pin, salt: saltBytes, iterations: iterations));
  }

  /// Hashing asinkron di background isolate (`compute`) agar tidak memblokir UI.
  static Future<String> hashPinAsync(
    String pin, {
    int iterations = defaultPbkdf2Iterations,
  }) {
    final Random rng = Random.secure();
    final Uint8List saltBytes = Uint8List.fromList(
      List<int>.generate(16, (_) => rng.nextInt(256)),
    );
    return compute(
      _hashPinWithSalt,
      (pin: pin, salt: saltBytes, iterations: iterations),
    );
  }

  /// Verifikasi sinkron (mendukung `v2` PBKDF2-HMAC-SHA256, `v1` legacy, dan plaintext lama).
  static bool verifyPin(String pin, String stored) {
    return _verifyPinPayload((pin: pin, stored: stored));
  }

  /// Verifikasi asinkron di background isolate (`compute`).
  static Future<bool> verifyPinAsync(String pin, String stored) {
    return compute(_verifyPinPayload, (pin: pin, stored: stored));
  }

  static String _hashPinWithSalt(
    ({String pin, Uint8List salt, int iterations}) args,
  ) {
    final Uint8List dk = _pbkdf2HmacSha256(
      Uint8List.fromList(utf8.encode(args.pin)),
      args.salt,
      args.iterations,
    );
    return '$_v2Prefix:${args.iterations}:${_bytesToHex(args.salt)}:${_bytesToHex(dk)}';
  }

  static bool _verifyPinPayload(({String pin, String stored}) args) {
    final String pin = args.pin;
    final String stored = args.stored;
    if (!isHashed(stored)) {
      return _constantTimeEquals(pin, stored);
    }
    final List<String> parts = stored.split(':');
    if (parts.length == 4 && parts[0] == _v2Prefix) {
      final int? iterations = int.tryParse(parts[1]);
      final List<int>? saltBytes = _hexToBytes(parts[2]);
      if (iterations == null || iterations < 1000 || saltBytes == null) {
        return false;
      }
      final Uint8List dk = _pbkdf2HmacSha256(
        Uint8List.fromList(utf8.encode(pin)),
        Uint8List.fromList(saltBytes),
        iterations,
      );
      return _constantTimeEquals(_bytesToHex(dk), parts[3]);
    }
    if (parts.length == 3 && parts[0] == _v1Prefix) {
      final List<int>? saltBytes = _hexToBytes(parts[1]);
      if (saltBytes == null) {
        return false;
      }
      final String expected = _stretchV1(pin, saltBytes);
      return _constantTimeEquals(expected, parts[2]);
    }
    return false;
  }

  /// PBKDF2-HMAC-SHA256 (RFC 2898) untuk 1 blok output 32-byte (256-bit).
  static Uint8List _pbkdf2HmacSha256(
    Uint8List password,
    Uint8List salt,
    int iterations,
  ) {
    // Precompute key pads once for all iterations
    final Uint8List keyBlock = Uint8List(64);
    if (password.length > 64) {
      final Uint8List hashedKey = _sha256(password);
      keyBlock.setRange(0, hashedKey.length, hashedKey);
    } else {
      keyBlock.setRange(0, password.length, password);
    }
    final Uint8List ipad = Uint8List(64);
    final Uint8List opad = Uint8List(64);
    for (int i = 0; i < 64; i++) {
      ipad[i] = keyBlock[i] ^ 0x36;
      opad[i] = keyBlock[i] ^ 0x5c;
    }

    // U_1 = PRF(Password, Salt || INT_32_BE(1))
    final Uint8List saltWithIndex = Uint8List(salt.length + 4);
    saltWithIndex.setRange(0, salt.length, salt);
    saltWithIndex[salt.length + 3] = 1;

    Uint8List u = _hmacSha256WithPads(ipad, opad, saltWithIndex);
    final Uint8List result = Uint8List.fromList(u);

    for (int i = 1; i < iterations; i++) {
      u = _hmacSha256WithPads(ipad, opad, u);
      for (int j = 0; j < 32; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }

  static Uint8List _hmacSha256WithPads(
    Uint8List ipad,
    Uint8List opad,
    Uint8List message,
  ) {
    final Uint8List innerInput = Uint8List(64 + message.length);
    innerInput.setRange(0, 64, ipad);
    innerInput.setRange(64, 64 + message.length, message);
    final Uint8List innerHash = _sha256(innerInput);

    final Uint8List outerInput = Uint8List(96);
    outerInput.setRange(0, 64, opad);
    outerInput.setRange(64, 96, innerHash);
    return _sha256(outerInput);
  }

  static String _stretchV1(String pin, List<int> saltBytes) {
    final List<int> pinBytes = utf8.encode(pin);
    Uint8List acc = _sha256(Uint8List.fromList(<int>[...saltBytes, ...pinBytes]));
    for (int i = 1; i < _v1Iterations; i++) {
      acc = _sha256(Uint8List.fromList(<int>[...acc, ...saltBytes, ...pinBytes]));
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

  static int _rotr(int x, int n) =>
      ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

  static Uint8List _sha256(Uint8List input) {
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
        final int s0 =
            _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
        final int s1 =
            _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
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
