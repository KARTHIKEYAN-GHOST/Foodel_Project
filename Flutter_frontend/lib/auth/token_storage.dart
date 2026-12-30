import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

class TokenStorage {
  static const String accessTokenKey = '${AppConfig.flavor}_access_token';
  static const String refreshTokenKey = '${AppConfig.flavor}_refresh_token';
  final FlutterSecureStorage storage = const FlutterSecureStorage();

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await storage.write(
      key: accessTokenKey,
      value: accessToken,
    );

    await storage.write(
      key: refreshTokenKey,
      value: refreshToken,
    );
  }

  Future<String?> getAccessToken() async {
    return storage.read(key: accessTokenKey);
  }

  Future<String?> getRefreshToken() async {
    return storage.read(key: refreshTokenKey);
  }

  Future<void> clearTokens() async {
    await storage.delete(key: accessTokenKey);
    await storage.delete(key: refreshTokenKey);
  }

  Future<bool> hasTokens() async {
    final accessToken = await getAccessToken();
    final refreshToken = await getRefreshToken();

    return accessToken != null && refreshToken != null;
  }
}