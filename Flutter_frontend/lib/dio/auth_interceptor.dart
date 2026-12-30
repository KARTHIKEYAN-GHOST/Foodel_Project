import 'package:dio/dio.dart';
import '../auth/token_storage.dart';

class AuthInterceptor extends QueuedInterceptorsWrapper {
  final Dio dio;
  final TokenStorage tokenStorage;
  final Future<bool> Function() refreshAccessToken;
  final Future<void> Function() onAuthenticationFailed;

  Future<void>? refreshFuture;

  AuthInterceptor({
    required this.dio,
    required this.tokenStorage,
    required this.refreshAccessToken,
    required this.onAuthenticationFailed,
  });

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final accessToken = await tokenStorage.getAccessToken();

      if (accessToken != null && accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }

      handler.next(options);
    } catch (e) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: e,
        ),
      );
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;

    if (err.response?.statusCode != 401 ||
        options.extra['authRetry'] == true) {
      handler.next(err);
      return;
    }

    try {
      final currentAccessToken = await tokenStorage.getAccessToken();
      final failedAuthorization = options.headers['Authorization'];

      if (currentAccessToken != null &&
          currentAccessToken.isNotEmpty &&
          failedAuthorization != 'Bearer $currentAccessToken') {
        options.headers['Authorization'] = 'Bearer $currentAccessToken';
        options.extra['authRetry'] = true;

        final response = await dio.fetch<dynamic>(options);
        handler.resolve(response);
        return;
      }

      refreshFuture ??= _refreshAccessToken();
      await refreshFuture;
      refreshFuture = null;

      final newAccessToken = await tokenStorage.getAccessToken();

      if (newAccessToken == null || newAccessToken.isEmpty) {
        await onAuthenticationFailed();
        handler.next(err);
        return;
      }

      options.headers['Authorization'] = 'Bearer $newAccessToken';
      options.extra['authRetry'] = true;

      final response = await dio.fetch<dynamic>(options);
      handler.resolve(response);
    } catch (e) {
      refreshFuture = null;

      try {
        await onAuthenticationFailed();
      } catch (e) {
        return;
      }

      handler.next(err);
    }
  }

  Future<void> _refreshAccessToken() async {
    final success = await refreshAccessToken();

    if (!success) {
      throw Exception('Access token refresh failed.');
    }
  }
}