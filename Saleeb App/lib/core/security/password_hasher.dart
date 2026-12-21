import 'dart:convert';
import 'dart:math';

/// Salted, iterated SHA-256 used by the **mock** credential store so that no
/// password is ever kept in plain text (not in assets, not in storage, not in
/// logs). Format: `v1$<salt>$<hex digest>`.
///
/// Production must NOT use this: the backend hashes with Argon2id or bcrypt
/// (see `lib/features/accounts/README.md`). The mock keeps the same
/// *shape* (opaque hash string, verify function) so the repository contract
/// does not change.
abstract final class PasswordHasher {
  static const _rounds = 1000;
  static const _alphabet = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKMNPQRSTUVWXYZ23456789';

  static String hash(String password, {String? salt}) {
    final s = salt ?? _randomString(16, _alphabet, Random.secure());
    return 'v1\$$s\$${_digest(password, s)}';
  }

  static bool verify(String password, String? stored) {
    if (stored == null) return false;
    final parts = stored.split(r'$');
    if (parts.length != 3 || parts[0] != 'v1') return false;
    final actual = _digest(password, parts[1]);
    final expected = parts[2];
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }

  static bool isHash(String? v) => v != null && v.startsWith(r'v1$') && v.split(r'$').length == 3;

  /// A random temporary password without look-alike characters.
  static String generateTemporary({Random? random, int length = 10}) {
    final r = random ?? Random.secure();
    const letters = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKMNPQRSTUVWXYZ';
    const digits = '23456789';
    final chars = [for (var i = 0; i < length - 2; i++) letters[r.nextInt(letters.length)], digits[r.nextInt(digits.length)], digits[r.nextInt(digits.length)]]..shuffle(r);
    return chars.join();
  }

  static String _randomString(int n, String alphabet, Random r) => String.fromCharCodes([for (var i = 0; i < n; i++) alphabet.codeUnitAt(r.nextInt(alphabet.length))]);

  static String _digest(String password, String salt) {
    final material = utf8.encode('$salt:$password');
    var h = _sha256(material);
    for (var i = 1; i < _rounds; i++) {
      h = _sha256([...h, ...material]);
    }
    return h.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  // --------------------------------------------------------------- SHA-256

  static const _k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  static const _mask = 0xffffffff;

  static int _rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & _mask;

  static List<int> _sha256(List<int> message) {
    final h = <int>[0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19];
    final bitLen = message.length * 8;
    final padded = [...message, 0x80];
    while (padded.length % 64 != 56) {
      padded.add(0);
    }
    for (var i = 7; i >= 0; i--) {
      padded.add((bitLen >> (8 * i)) & 0xff);
    }
    final w = List<int>.filled(64, 0);
    for (var off = 0; off < padded.length; off += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = (padded[off + 4 * i] << 24) | (padded[off + 4 * i + 1] << 16) | (padded[off + 4 * i + 2] << 8) | padded[off + 4 * i + 3];
      }
      for (var i = 16; i < 64; i++) {
        final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
        final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & _mask;
      }
      var a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7];
      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & _mask) & g);
        final t1 = (hh + s1 + ch + _k[i] + w[i]) & _mask;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final t2 = (s0 + maj) & _mask;
        hh = g;
        g = f;
        f = e;
        e = (d + t1) & _mask;
        d = c;
        c = b;
        b = a;
        a = (t1 + t2) & _mask;
      }
      h[0] = (h[0] + a) & _mask;
      h[1] = (h[1] + b) & _mask;
      h[2] = (h[2] + c) & _mask;
      h[3] = (h[3] + d) & _mask;
      h[4] = (h[4] + e) & _mask;
      h[5] = (h[5] + f) & _mask;
      h[6] = (h[6] + g) & _mask;
      h[7] = (h[7] + hh) & _mask;
    }
    return [for (final v in h) ...[(v >> 24) & 0xff, (v >> 16) & 0xff, (v >> 8) & 0xff, v & 0xff]];
  }
}
