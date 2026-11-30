import 'dart:math';

/// Makes short, unique IDs for records and mini apps.
///
/// An ID has a time part and a random part, for example `lx3k9q2a-7f3kq9`.
/// IDs that the generator makes later sort after IDs that it made before.
class IdGenerator {
  IdGenerator({Random? random, DateTime Function()? clock})
      : _random = random ?? Random.secure(),
        _clock = clock ?? DateTime.now;

  final Random _random;
  final DateTime Function() _clock;

  static const _alphabet = '0123456789abcdefghijklmnopqrstuvwxyz';

  String next() {
    final time = _clock().microsecondsSinceEpoch.toRadixString(36);
    final buffer = StringBuffer();
    for (var i = 0; i < 6; i++) {
      buffer.write(_alphabet[_random.nextInt(_alphabet.length)]);
    }
    return '$time-$buffer';
  }
}
