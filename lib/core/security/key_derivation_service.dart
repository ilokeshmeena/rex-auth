import 'package:cryptography/cryptography.dart';

class KeyDerivationService {
  const KeyDerivationService({
    this.iterations = 150000,
    this.keyLengthBits = 256,
  });

  final int iterations;
  final int keyLengthBits;

  Future<SecretKey> deriveKey({
    required String input,
    required List<int> salt,
  }) {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: keyLengthBits,
    );

    return pbkdf2.deriveKeyFromPassword(password: input, nonce: salt);
  }
}
