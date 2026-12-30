import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class PkcePair {
  final String verifier;
  final String challenge;

  const PkcePair({
    required this.verifier,
    required this.challenge,
  });
}

class Pkce {
  static String generateVerifier() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (context) => random.nextInt(256));

    return base64UrlEncode(bytes).replaceAll("=", "");
  }

  static String generateChallenge(String verifier) {
    final digest = sha256.convert(utf8.encode(verifier));

    return base64UrlEncode(digest.bytes).replaceAll("=", "");
  }

  static PkcePair generate() {
    final verifier = generateVerifier();

    final challenge = generateChallenge(verifier);

    return PkcePair(
      verifier: verifier,
      challenge: challenge,
    );
  }

  static String generateState() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (context) => random.nextInt(256));

    return base64UrlEncode(bytes).replaceAll("=", "");
  }
}